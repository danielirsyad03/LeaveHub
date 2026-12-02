package com.leavehub;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;

import java.io.IOException;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;


@WebServlet("/calendar")
public class CalendarServlet extends HttpServlet {

    private static final long serialVersionUID = 1L;


    @Override
    protected void doGet(
            HttpServletRequest request,
            HttpServletResponse response)
            throws ServletException, IOException {


        // =====================================================
        // 1. CHECK LOGIN
        // =====================================================

        HttpSession session =
                request.getSession(false);


        if (
            session == null ||
            session.getAttribute("userId") == null
        ) {

            response.sendRedirect(
                request.getContextPath() + "/"
            );

            return;
        }


        int userId;


        try {

            userId =
                    Integer.parseInt(
                        session
                            .getAttribute("userId")
                            .toString()
                    );

        } catch (Exception e) {

            session.invalidate();

            response.sendRedirect(
                request.getContextPath() + "/"
            );

            return;
        }


        // =====================================================
        // 2. GET ROLE
        // =====================================================

        Object roleObject =
                session.getAttribute(
                    "userRole"
                );


        if (roleObject == null) {

            session.invalidate();

            response.sendRedirect(
                request.getContextPath() + "/"
            );

            return;
        }


        String userRole =
                roleObject
                    .toString()
                    .trim()
                    .toUpperCase();


        // =====================================================
        // 3. ROLE CHECK
        // =====================================================

        boolean isHR =
                "HR".equals(
                    userRole
                );


        boolean isUnitHead = "HOD".equals(userRole)
                || Boolean.TRUE.equals(session.getAttribute("canBeUnitHead"));
        boolean isLeaveApprover = "HOD".equals(userRole)
                || Boolean.TRUE.equals(session.getAttribute("canBeLeaveApprover"));
        boolean isHOD = isUnitHead || isLeaveApprover;


        boolean isStaff =
                "STAFF".equals(
                    userRole
                );


        boolean isManagement =
                "MANAGEMENT".equals(
                    userRole
                );
        boolean hasGlobalCalendarScope = isHR || (isManagement && !isHOD);


        // =====================================================
        // 4. INVALID ROLE
        // =====================================================

        if (
            !isHR &&
            !isHOD &&
            !isStaff &&
            !isManagement
        ) {

            response.sendError(
                HttpServletResponse.SC_FORBIDDEN
            );

            return;
        }


        // =====================================================
        // 5. DATA LISTS
        // =====================================================

        List<Map<String, Object>> applications =
                new ArrayList<>();


        List<Map<String, Object>> publicHolidays =
                new ArrayList<>();


        // =====================================================
        // 6. BASE SELECT
        // =====================================================

        String selectSQL = """

            SELECT
                l.id,
                l.application_no,
                l.user_id,

                u.name AS staff_name,
                u.email AS staff_email,
                u.department,
                u.hod_id,

                l.leave_type,
                l.other_leave_type,
                l.start_date,
                l.end_date,
                l.duration,
                l.reason,
                l.status

            FROM leave_applications l

            JOIN users u
                ON l.user_id = u.id

        """;


        // =====================================================
        // 7. SQL BY ROLE
        //
        // HR:
        //   Semua jadual cuti staf
        //
        // MANAGEMENT:
        //   Semua jadual cuti staf
        //
        // Pegawai Semakan Cuti / Ketua Unit:
        //   1. Permohonan sendiri
        //   2. Applications routed to them as main/backup reviewer
        //   3. Applications assigned to them for unit-head support
        //
        // STAFF:
        //   Permohonan sendiri
        //
        // REJECTED dan CANCELLED tidak dipaparkan.
        // =====================================================

        String sql;


        // =====================================================
        // HR / MANAGEMENT
        // =====================================================

        if (hasGlobalCalendarScope) {

            sql = selectSQL + """

                WHERE l.status IN
                (
                    'PENDING_HEAD',
                    'PENDING_ADMIN',
                    'PENDING_MANAGEMENT',
                    'PENDING',
                    'APPROVED'
                )

                ORDER BY
                    l.start_date ASC,
                    u.name ASC

            """;


        // =====================================================
        // Reviewer and unit-head permissions are combined. Each user sees
        // requests routed to them, whether through review or support.
        // =====================================================

        } else if (isHOD) {

            sql = selectSQL + """

                WHERE
                (
                    l.user_id = ?
                    OR
                    u.hod_id = ?
                    OR
                    u.leave_approver_id = ?
                    OR
                    u.backup_leave_approver_id = ?
                )

                AND l.status IN
                (
                    'PENDING_HEAD',
                    'PENDING_ADMIN',
                    'PENDING_MANAGEMENT',
                    'PENDING',
                    'APPROVED'
                )

                ORDER BY
                    l.start_date ASC,
                    u.name ASC

            """;


        // =====================================================
        // STAFF
        // =====================================================

        } else {

            sql = selectSQL + """

                WHERE l.user_id = ?

                AND l.status IN
                (
                    'PENDING_HEAD',
                    'PENDING_ADMIN',
                    'PENDING_MANAGEMENT',
                    'PENDING',
                    'APPROVED'
                )

                ORDER BY
                    l.start_date ASC

            """;
        }


        // =====================================================
        // 8. DATABASE
        // =====================================================

        try (
            Connection con =
                    DBConnection.getConnection()
        ) {


            // =================================================
            // LOAD LEAVE APPLICATIONS
            // =================================================

            try (
                PreparedStatement ps =
                        con.prepareStatement(
                            sql
                        )
            ) {


                // =============================================
                // Reviewer and unit-head queue: own application, unit
                // support assignment, primary reviewer, or backup reviewer.
                // =============================================

                if (!hasGlobalCalendarScope && isHOD) {

                    ps.setInt(
                        1,
                        userId
                    );


                    ps.setInt(
                        2,
                        userId
                    );
                    ps.setInt(3, userId);
                    ps.setInt(4, userId);


                // =============================================
                // STAFF
                //
                // ONE parameter:
                //
                // Own application only
                // =============================================

                } else if (isStaff) {

                    ps.setInt(
                        1,
                        userId
                    );
                }


                try (
                    ResultSet rs =
                            ps.executeQuery()
                ) {


                    while (
                        rs.next()
                    ) {


                        Map<String, Object> row =
                                new HashMap<>();


                        // =====================================
                        // APPLICATION ID
                        // =====================================

                        row.put(
                            "id",
                            rs.getInt(
                                "id"
                            )
                        );


                        // =====================================
                        // APPLICATION NUMBER
                        // =====================================

                        String applicationNo =
                                rs.getString(
                                    "application_no"
                                );


                        if (
                            applicationNo == null ||
                            applicationNo.isBlank()
                        ) {

                            applicationNo =
                                    "PKB-CUTI-"
                                    +
                                    rs.getInt(
                                        "id"
                                    );
                        }


                        row.put(
                            "application_no",
                            applicationNo
                        );


                        // =====================================
                        // USER ID
                        // =====================================

                        int applicationUserId =
                                rs.getInt(
                                    "user_id"
                                );


                        row.put(
                            "user_id",
                            applicationUserId
                        );


                        // =====================================
                        // OWN APPLICATION
                        //
                        // Useful for calendar.jsp if later we
                        // want to distinguish HOD's own leave.
                        // =====================================

                        row.put(
                            "own_application",
                            applicationUserId == userId
                        );


                        // =====================================
                        // STAFF NAME
                        // =====================================

                        row.put(
                            "staff_name",
                            rs.getString(
                                "staff_name"
                            )
                        );


                        // =====================================
                        // STAFF EMAIL
                        // =====================================

                        row.put(
                            "staff_email",
                            rs.getString(
                                "staff_email"
                            )
                        );


                        // =====================================
                        // DEPARTMENT
                        // =====================================

                        row.put(
                            "department",
                            rs.getString(
                                "department"
                            )
                        );


                        // =====================================
                        // HOD ID
                        // =====================================

                        int hodId =
                                rs.getInt(
                                    "hod_id"
                                );


                        if (
                            rs.wasNull()
                        ) {

                            row.put(
                                "hod_id",
                                null
                            );

                        } else {

                            row.put(
                                "hod_id",
                                hodId
                            );
                        }


                        // =====================================
                        // LEAVE TYPE
                        // =====================================

                        row.put(
                            "leave_type",
                            rs.getString(
                                "leave_type"
                            )
                        );


                        // =====================================
                        // OTHER LEAVE TYPE
                        // =====================================

                        row.put(
                            "other_leave_type",
                            rs.getString(
                                "other_leave_type"
                            )
                        );


                        // =====================================
                        // START DATE
                        // =====================================

                        row.put(
                            "start_date",
                            rs.getDate(
                                "start_date"
                            )
                        );


                        // =====================================
                        // END DATE
                        // =====================================

                        row.put(
                            "end_date",
                            rs.getDate(
                                "end_date"
                            )
                        );


                        // =====================================
                        // DURATION
                        // =====================================

                        row.put(
                            "duration",
                            rs.getInt(
                                "duration"
                            )
                        );


                        // =====================================
                        // REASON
                        // =====================================

                        row.put(
                            "reason",
                            rs.getString(
                                "reason"
                            )
                        );


                        // =====================================
                        // STATUS
                        // =====================================

                        String status =
                                rs.getString(
                                    "status"
                                );


                        row.put(
                            "status",
                            status
                        );


                        // =====================================
                        // STATUS LABEL
                        //
                        // Useful if calendar.jsp needs it.
                        // =====================================

                        row.put(
                            "status_label",
                            getStatusLabel(
                                status
                            )
                        );


                        // =====================================
                        // ADD
                        // =====================================

                        applications.add(
                            row
                        );
                    }
                }
            }


            // =================================================
            // LOAD ACTIVE PUBLIC HOLIDAYS
            //
            // Semua role melihat cuti umum yang sama.
            // =================================================

            publicHolidays =
                    HolidayUtil
                        .getActivePublicHolidays(
                            con
                        );


        } catch (SQLException e) {

            throw new ServletException(
                "Tidak dapat memuatkan kalendar cuti.",
                e
            );
        }


        // =====================================================
        // 9. SEND DATA TO JSP
        // =====================================================

        request.setAttribute(
            "applications",
            applications
        );


        request.setAttribute(
            "publicHolidays",
            publicHolidays
        );


        request.setAttribute(
            "isHR",
            isHR
        );


        request.setAttribute(
            "isHOD",
            isHOD
        );

        request.setAttribute("isUnitHead", isUnitHead);
        request.setAttribute("isLeaveApprover", isLeaveApprover);


        request.setAttribute(
            "isStaff",
            isStaff
        );


        request.setAttribute(
            "isManagement",
            isManagement
        );


        request.setAttribute(
            "currentUserId",
            userId
        );


        // =====================================================
        // 10. PAGE TITLE
        // =====================================================

        request.setAttribute(
            "pageTitle",
            "Kalendar Cuti"
        );


        // =====================================================
        // 11. PAGE DESCRIPTION
        // =====================================================

        if (isHR || (isManagement && !isHOD)) {

            request.setAttribute(
                "pageDescription",
                "Lihat dan pantau jadual cuti semua staf serta cuti umum"
            );


        } else if (isHOD) {

            request.setAttribute(
                "pageDescription",
                "Lihat jadual cuti anda dan permohonan staf yang ditugaskan kepada anda untuk semakan atau sokongan, serta cuti umum"
            );


        } else {

            request.setAttribute(
                "pageDescription",
                "Lihat jadual cuti anda serta cuti umum"
            );
        }


        // =====================================================
        // 12. OPEN CALENDAR JSP
        // =====================================================

        request
            .getRequestDispatcher(
                "/calendar.jsp"
            )
            .forward(
                request,
                response
            );
    }


    // =========================================================
    // STATUS LABEL
    // =========================================================

    private String getStatusLabel(
            String status) {


        if (status == null) {

            return "—";
        }


        String normalized =
                status
                    .trim()
                    .toUpperCase();


        switch (normalized) {


            case "APPROVED":

                return "Diluluskan";


            case "PENDING_MANAGEMENT":

                return "Dalam Proses";


            case "PENDING_HEAD":

                return "Dalam Proses";


            case "PENDING_ADMIN":

                return "Dalam Proses";


            case "PENDING":

                return "Dalam Proses";


            case "REJECTED":

                return "Tidak Diluluskan";


            case "CANCELLED":

                return "Dibatalkan";


            default:

                return normalized;
        }
    }
}
