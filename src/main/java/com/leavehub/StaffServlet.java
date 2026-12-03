package com.leavehub;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;

import java.io.IOException;
import java.security.SecureRandom;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import java.sql.Types;

import java.time.Year;
import java.time.LocalDate;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;


@WebServlet("/staff")
public class StaffServlet extends HttpServlet {

    private static final long serialVersionUID = 1L;


    // =========================================================
    // DEFAULT LEAVE QUOTAS
    // =========================================================

    private static final int DEFAULT_SHARED_ANNUAL_EMERGENCY = 50;
    private static final int DEFAULT_MEDICAL_LEAVE = 30;
    private static final int DEFAULT_MATERNITY_LEAVE = 98;
    private static final int DEFAULT_MARRIAGE_LEAVE = 7;
    private static final int DEFAULT_COMPASSIONATE_LEAVE = 10;


    // =========================================================
    // TEMP PASSWORD
    // =========================================================

    private static final SecureRandom RANDOM =
        new SecureRandom();


    private static final String TEMP_PASSWORD_CHARS =
        "ABCDEFGHJKLMNPQRSTUVWXYZ"
        + "abcdefghijkmnopqrstuvwxyz"
        + "23456789";


    // =========================================================
    // GET
    // =========================================================

    @Override
    protected void doGet(
            HttpServletRequest request,
            HttpServletResponse response)
            throws ServletException, IOException {


        // =====================================================
        // HR ONLY
        // =====================================================

        if (!isHR(request)) {

            response.sendError(
                HttpServletResponse.SC_FORBIDDEN
            );

            return;
        }


        int currentYear =
            Year.now().getValue();


        List<Map<String, Object>> staff =
            new ArrayList<>();


        List<Map<String, Object>> hods =
            new ArrayList<>();

        List<Map<String, Object>> departments =
            new ArrayList<>();


        List<Map<String, Object>> leaveTypes =
            new ArrayList<>();


        // =====================================================
        // USERS
        // =====================================================

        String staffSql = """

            SELECT
                u.id,
                u.name,
                u.position,
                u.appointment_date,
                u.email,
                u.role,
                u.department,
                u.hod_id,
                u.backup_hod_id,
                u.leave_approver_id,
                u.backup_leave_approver_id,
                u.is_active,
                u.can_be_unit_head,
                u.can_be_leave_approver,
                h.name AS hod_name,
                bh.name AS backup_hod_name,
                la.name AS leave_approver_name,
                ba.name AS backup_leave_approver_name,
                u.force_password_change

            FROM users u

            LEFT JOIN users h
                ON u.hod_id = h.id

            LEFT JOIN users bh
                ON u.backup_hod_id = bh.id

            LEFT JOIN users la
                ON u.leave_approver_id = la.id

            LEFT JOIN users ba
                ON u.backup_leave_approver_id = ba.id

            ORDER BY
                CASE u.role
                    WHEN 'HR' THEN 1
                    WHEN 'MANAGEMENT' THEN 2
                    WHEN 'STAFF' THEN 3
                    ELSE 5
                END,
                u.name ASC

        """;


        // =====================================================
        // HODS
        // =====================================================

        String hodSql = """

            SELECT
                id,
                name,
                position,
                role,
                department,
                can_be_unit_head,
                can_be_leave_approver

            FROM users

            WHERE is_active = 1

            ORDER BY
                department ASC,
                name ASC

        """;


        // =====================================================
        // LEAVE TYPES
        // =====================================================

        String leaveTypeSql = """

            SELECT
                leave_type_id,
                leave_type_name,
                requires_document

            FROM leave_types

            WHERE is_active = 1

            ORDER BY
                leave_type_id ASC

        """;


        // =====================================================
        // BALANCES
        // =====================================================

        String balanceSql = """

            SELECT
                lb.balance_id,
                lb.leave_type_id,
                lt.leave_type_name,
                lb.leave_year,
                lb.entitlement,
                lb.carry_forward_days,
                lb.carry_forward_used,
                lb.used_days,
                lb.remaining_days

            FROM leave_balances lb

            INNER JOIN leave_types lt
                ON lt.leave_type_id =
                   lb.leave_type_id

            WHERE lb.user_id = ?
              AND lb.leave_year = ?

            ORDER BY
                lt.leave_type_id ASC

        """;


        try (
            Connection con =
                DBConnection.getConnection()
        ) {


            // =================================================
            // LOAD USERS
            // =================================================

            try (
                PreparedStatement ps =
                    con.prepareStatement(
                        staffSql
                    );

                ResultSet rs =
                    ps.executeQuery()
            ) {


                while (rs.next()) {


                    Map<String, Object> row =
                        new HashMap<>();


                    int userId =
                        rs.getInt(
                            "id"
                        );


                    row.put(
                        "id",
                        userId
                    );


                    row.put(
                        "name",
                        rs.getString(
                            "name"
                        )
                    );


                    row.put(
                        "position",
                        rs.getString(
                            "position"
                        )
                    );

                    row.put("appointmentDate", rs.getDate("appointment_date"));


                    row.put(
                        "email",
                        rs.getString(
                            "email"
                        )
                    );


                    row.put(
                        "role",
                        rs.getString(
                            "role"
                        )
                    );

                    row.put("isActive", rs.getBoolean("is_active"));
                    row.put("canBeUnitHead", rs.getBoolean("can_be_unit_head"));
                    row.put("canBeLeaveApprover", rs.getBoolean("can_be_leave_approver"));


                    row.put(
                        "department",
                        rs.getString(
                            "department"
                        )
                    );


                    int hodId =
                        rs.getInt(
                            "hod_id"
                        );


                    if (rs.wasNull()) {

                        row.put(
                            "hodId",
                            null
                        );

                    } else {

                        row.put(
                            "hodId",
                            hodId
                        );
                    }

                    int backupHodId = rs.getInt("backup_hod_id");
                    row.put("backupHodId", rs.wasNull() ? null : backupHodId);

                    int leaveApproverId = rs.getInt("leave_approver_id");
                    row.put("leaveApproverId", rs.wasNull() ? null : leaveApproverId);

                    int backupLeaveApproverId = rs.getInt("backup_leave_approver_id");
                    row.put("backupLeaveApproverId", rs.wasNull() ? null : backupLeaveApproverId);


                    row.put(
                        "hodName",
                        rs.getString(
                            "hod_name"
                        )
                    );

                    row.put("backupHodName", rs.getString("backup_hod_name"));
                    row.put("leaveApproverName", rs.getString("leave_approver_name"));
                    row.put("backupLeaveApproverName", rs.getString("backup_leave_approver_name"));


                    row.put(
                        "forcePasswordChange",
                        rs.getBoolean(
                            "force_password_change"
                        )
                    );


                    // =========================================
                    // CURRENT YEAR BALANCES
                    // =========================================

                    List<Map<String, Object>> balances =
                        new ArrayList<>();


                    try (
                        PreparedStatement balancePs =
                            con.prepareStatement(
                                balanceSql
                            )
                    ) {


                        balancePs.setInt(
                            1,
                            userId
                        );


                        balancePs.setInt(
                            2,
                            currentYear
                        );


                        try (
                            ResultSet balanceRs =
                                balancePs.executeQuery()
                        ) {


                            while (
                                balanceRs.next()
                            ) {


                                Map<String, Object> balance =
                                    new HashMap<>();


                                balance.put(
                                    "balanceId",
                                    balanceRs.getInt(
                                        "balance_id"
                                    )
                                );


                                balance.put(
                                    "leaveTypeId",
                                    balanceRs.getInt(
                                        "leave_type_id"
                                    )
                                );


                                balance.put(
                                    "leaveTypeName",
                                    balanceRs.getString(
                                        "leave_type_name"
                                    )
                                );


                                balance.put(
                                    "leaveYear",
                                    balanceRs.getInt(
                                        "leave_year"
                                    )
                                );


                                balance.put(
                                    "entitlement",
                                    balanceRs.getInt(
                                        "entitlement"
                                    )
                                );


                                balance.put(
                                    "carryForwardDays",
                                    balanceRs.getInt(
                                        "carry_forward_days"
                                    )
                                );


                                balance.put(
                                    "carryForwardUsed",
                                    balanceRs.getInt(
                                        "carry_forward_used"
                                    )
                                );


                                balance.put(
                                    "usedDays",
                                    balanceRs.getInt(
                                        "used_days"
                                    )
                                );


                                balance.put(
                                    "remainingDays",
                                    balanceRs.getInt(
                                        "remaining_days"
                                    )
                                );


                                balances.add(
                                    balance
                                );
                            }
                        }
                    }


                    row.put(
                        "balances",
                        balances
                    );


                    staff.add(
                        row
                    );
                }
            }


            // =================================================
            // LOAD HODS
            // =================================================

            try (
                PreparedStatement ps =
                    con.prepareStatement(
                        hodSql
                    );

                ResultSet rs =
                    ps.executeQuery()
            ) {


                while (rs.next()) {


                    Map<String, Object> hod =
                        new HashMap<>();


                    hod.put(
                        "id",
                        rs.getInt(
                            "id"
                        )
                    );


                    hod.put(
                        "name",
                        rs.getString(
                            "name"
                        )
                    );


                    hod.put(
                        "position",
                        rs.getString(
                            "position"
                        )
                    );

                    hod.put("role", rs.getString("role"));
                    hod.put("canBeUnitHead", rs.getBoolean("can_be_unit_head"));
                    hod.put("canBeLeaveApprover", rs.getBoolean("can_be_leave_approver"));


                    hod.put(
                        "department",
                        rs.getString(
                            "department"
                        )
                    );


                    hods.add(
                        hod
                    );
                }
            }


            // =================================================
            // LOAD LEAVE TYPES
            // =================================================

            try (
                PreparedStatement ps =
                    con.prepareStatement(
                        leaveTypeSql
                    );

                ResultSet rs =
                    ps.executeQuery()
            ) {


                while (rs.next()) {


                    Map<String, Object> leaveType =
                        new HashMap<>();


                    leaveType.put(
                        "id",
                        rs.getInt(
                            "leave_type_id"
                        )
                    );


                    leaveType.put(
                        "name",
                        rs.getString(
                            "leave_type_name"
                        )
                    );


                    leaveType.put(
                        "requiresDocument",
                        rs.getBoolean(
                            "requires_document"
                        )
                    );


                    leaveTypes.add(
                        leaveType
                    );
                }
            }

            try (PreparedStatement ps = con.prepareStatement(
                    "SELECT department_id, department_name FROM departments ORDER BY department_name ASC");
                 ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Map<String, Object> department = new HashMap<>();
                    department.put("id", rs.getInt("department_id"));
                    department.put("name", rs.getString("department_name"));
                    departments.add(department);
                }
            }


        } catch (SQLException e) {


            throw new ServletException(
                "Tidak dapat memuatkan maklumat staf.",
                e
            );
        }


        // =====================================================
        // JSP ATTRIBUTES
        // =====================================================

        request.setAttribute(
            "staff",
            staff
        );


        request.setAttribute(
            "hods",
            hods
        );

        request.setAttribute("departments", departments);


        request.setAttribute(
            "leaveTypes",
            leaveTypes
        );


        request.setAttribute(
            "currentYear",
            currentYear
        );


        request.setAttribute(
            "pageTitle",
            "Pengurusan Staf"
        );


        request
            .getRequestDispatcher(
                "/staff.jsp"
            )
            .forward(
                request,
                response
            );
    }


    // =========================================================
    // POST
    // =========================================================

    @Override
    protected void doPost(
            HttpServletRequest request,
            HttpServletResponse response)
            throws ServletException, IOException {


        request.setCharacterEncoding(
            "UTF-8"
        );


        if (!isHR(request)) {

            response.sendError(
                HttpServletResponse.SC_FORBIDDEN
            );

            return;
        }


        String action =
            clean(
                request.getParameter(
                    "action"
                )
            );


        // =====================================================
        // CLEAR TEMP PASSWORD
        //
        // Tidak perlu Audit Trail.
        // =====================================================

        if (
            "clearTemp".equalsIgnoreCase(
                action
            )
        ) {


            HttpSession session =
                request.getSession(false);


            if (session != null) {


                session.removeAttribute(
                    "temporaryPassword"
                );


                session.removeAttribute(
                    "temporaryEmail"
                );

                session.removeAttribute(
                    "temporaryPasswordReset"
                );
            }


            response.sendRedirect(
                request.getContextPath()
                + "/staff"
            );


            return;
        }


        try {


            switch (
                action.toLowerCase()
            ) {


                case "add":

                    addUser(
                        request,
                        response
                    );

                    break;


                case "edit":

                    editUser(
                        request,
                        response
                    );

                    break;

                case "setapprover":

                    setLeaveApprover(request, response);

                    break;

                case "setunithead":

                    setUnitHeadSupport(request, response);

                    break;

                case "updatepermissions":

                    updateUserPermissions(request, response);

                    break;

                case "updateroleeligibility":

                    updateRoleEligibility(request, response);

                    break;

                case "setappointmentdate":

                    setAppointmentDate(request, response);

                    break;

                case "adddepartment":
                    saveDepartment(request, response, false);
                    break;

                case "updatedepartment":
                    saveDepartment(request, response, true);
                    break;

                case "deletedepartment":
                    deleteDepartment(request, response);
                    break;


                case "delete":

                    deleteUser(
                        request,
                        response
                    );

                    break;

                case "restore":
                    restoreUser(request, response);
                    break;


                case "resetpassword":

                    resetTemporaryPassword(
                        request,
                        response
                    );

                    break;


                default:

                    response.sendRedirect(
                        request.getContextPath()
                        + "/staff?error=invalidAction"
                    );

                    break;
            }


        } catch (SQLException e) {


            throw new ServletException(
                "Operasi pengurusan staf gagal.",
                e
            );
        }
    }

    private void setLeaveApprover(
            HttpServletRequest request,
            HttpServletResponse response)
            throws SQLException, IOException {

        Integer staffId = parsePositiveInteger(request.getParameter("id"));
        Integer approverId = parsePositiveInteger(request.getParameter("approverId"));
        Integer backupApproverId = parsePositiveInteger(request.getParameter("backupApproverId"));
        if (staffId == null) {
            response.sendRedirect(request.getContextPath() + "/staff?error=notFound");
            return;
        }

        try (Connection con = DBConnection.getConnection()) {
            con.setAutoCommit(false);
            try {
                String staffSql = "SELECT name, department, role, leave_approver_id, backup_leave_approver_id FROM users WHERE id = ? AND is_active = 1 FOR UPDATE";
                String staffName;
                String department;
                Integer previousHodId;
                Integer previousBackupHodId;
                try (PreparedStatement ps = con.prepareStatement(staffSql)) {
                    ps.setInt(1, staffId);
                    try (ResultSet rs = ps.executeQuery()) {
                        if (!rs.next() || !("STAFF".equals(rs.getString("role"))
                                || "HOD".equals(rs.getString("role"))
                                || "HR".equals(rs.getString("role"))
                                || "MANAGEMENT".equals(rs.getString("role")))) {
                            con.rollback();
                            response.sendRedirect(request.getContextPath() + "/staff?error=invalidApprover");
                            return;
                        }
                        staffName = rs.getString("name");
                        department = rs.getString("department");
                        int previous = rs.getInt("leave_approver_id");
                        previousHodId = rs.wasNull() ? null : previous;
                        int previousBackup = rs.getInt("backup_leave_approver_id");
                        previousBackupHodId = rs.wasNull() ? null : previousBackup;
                    }
                }

                if (approverId == null || approverId.equals(staffId) || !isValidLeaveApprover(con, approverId, department)) {
                    con.rollback();
                    response.sendRedirect(request.getContextPath() + "/staff?error=invalidApprover");
                    return;
                }

                if (backupApproverId != null && (backupApproverId.equals(approverId)
                        || backupApproverId.equals(staffId)
                        || !isValidLeaveApprover(con, backupApproverId, department))) {
                    con.rollback();
                    response.sendRedirect(request.getContextPath() + "/staff?error=invalidBackupApprover");
                    return;
                }

                try (PreparedStatement ps = con.prepareStatement("UPDATE users SET leave_approver_id = ?, backup_leave_approver_id = ? WHERE id = ?")) {
                    setNullableInteger(ps, 1, approverId);
                    setNullableInteger(ps, 2, backupApproverId);
                    ps.setInt(3, staffId);
                    ps.executeUpdate();
                }

                // Reconcile reviewer assignments on every still-pending
                // application. Older applications stored the reviewer who
                // was assigned at submission time, so changing the staff
                // assignment alone left the old person displayed/authorized.
                syncPendingLeaveApprovers(con, staffId, approverId, backupApproverId);

                if (!java.util.Objects.equals(previousHodId, approverId)
                        || !java.util.Objects.equals(previousBackupHodId, backupApproverId)) {
                    String approverName = lookupUserName(con, approverId);
                    String backupName = lookupUserName(con, backupApproverId);
                    ActivityLogUtil.log(con, request, "UPDATE_LEAVE_APPROVER",
                        "Menetapkan pegawai semakan cuti " + staffName + " kepada " + approverName
                            + " (utama) dan " + backupName + " (sandaran)",
                        "USER", staffId);
                }
                con.commit();
            } catch (SQLException | RuntimeException e) {
                try { con.rollback(); } catch (SQLException ignored) { }
                throw e;
            } finally {
                try { con.setAutoCommit(true); } catch (SQLException ignored) { }
            }
        }
        response.sendRedirect(request.getContextPath() + "/staff?success=approverUpdated");
    }

    private void syncPendingLeaveApprovers(
            Connection con,
            int staffId,
            Integer primaryApproverId,
            Integer backupApproverId) throws SQLException {
        List<Integer> pendingLeaveIds = new ArrayList<>();
        try (PreparedStatement ps = con.prepareStatement("""
                SELECT id
                FROM leave_applications
                WHERE user_id = ?
                  AND status IN ('PENDING', 'PENDING_HEAD', 'PENDING_ADMIN', 'PENDING_MANAGEMENT')
                FOR UPDATE
                """)) {
            ps.setInt(1, staffId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) pendingLeaveIds.add(rs.getInt("id"));
            }
        }

        for (Integer leaveId : pendingLeaveIds) {
            try (PreparedStatement ps = con.prepareStatement("""
                    UPDATE leave_approvals
                    SET decision = 'CANCELLED',
                        remarks = 'Penugasan Pegawai Semakan Cuti telah dikemas kini.',
                        decision_date = CURRENT_TIMESTAMP
                    WHERE leave_id = ?
                      AND approval_level IN ('HEAD_OF_UNIT', 'MANAGEMENT')
                      AND decision = 'PENDING'
                    """)) {
                ps.setInt(1, leaveId);
                ps.executeUpdate();
            }

            insertPendingLeaveApprover(con, leaveId, primaryApproverId);
            if (backupApproverId != null && !backupApproverId.equals(primaryApproverId)) {
                insertPendingLeaveApprover(con, leaveId, backupApproverId);
            }
        }
    }

    private void insertPendingLeaveApprover(Connection con, int leaveId, Integer approverId)
            throws SQLException {
        if (approverId == null) return;
        try (PreparedStatement ps = con.prepareStatement("""
                INSERT INTO leave_approvals
                    (leave_id, approver_id, approval_level, decision, remarks, decision_date)
                VALUES (?, ?, 'HEAD_OF_UNIT', 'PENDING', NULL, NULL)
                """)) {
            ps.setInt(1, leaveId);
            ps.setInt(2, approverId);
            ps.executeUpdate();
        }
    }

    private void setUnitHeadSupport(
            HttpServletRequest request,
            HttpServletResponse response)
            throws SQLException, IOException {

        Integer staffId = parsePositiveInteger(request.getParameter("id"));
        Integer unitHeadId = parsePositiveInteger(request.getParameter("unitHeadId"));
        if (staffId == null) {
            response.sendRedirect(request.getContextPath() + "/staff?error=notFound");
            return;
        }

        try (Connection con = DBConnection.getConnection()) {
            con.setAutoCommit(false);
            try {
                String staffName;
                String department;
                Integer oldUnitHeadId;
                try (PreparedStatement ps = con.prepareStatement(
                        "SELECT name, department, role, hod_id FROM users WHERE id = ? AND is_active = 1 FOR UPDATE")) {
                    ps.setInt(1, staffId);
                    try (ResultSet rs = ps.executeQuery()) {
                        if (!rs.next() || !"STAFF".equals(rs.getString("role"))) {
                            con.rollback();
                            response.sendRedirect(request.getContextPath() + "/staff?error=invalidUnitHead");
                            return;
                        }
                        staffName = rs.getString("name");
                        department = rs.getString("department");
                        int old = rs.getInt("hod_id");
                        oldUnitHeadId = rs.wasNull() ? null : old;
                    }
                }

                if (unitHeadId != null && (unitHeadId.equals(staffId)
                        || !isValidUnitHead(con, unitHeadId, department))) {
                    con.rollback();
                    response.sendRedirect(request.getContextPath() + "/staff?error=invalidUnitHead");
                    return;
                }

                try (PreparedStatement ps = con.prepareStatement(
                        "UPDATE users SET hod_id = ? WHERE id = ?")) {
                    setNullableInteger(ps, 1, unitHeadId);
                    ps.setInt(2, staffId);
                    ps.executeUpdate();
                }

                if (!java.util.Objects.equals(oldUnitHeadId, unitHeadId)) {
                    syncPendingUnitHeadSupport(con, staffId, unitHeadId);
                    ActivityLogUtil.log(con, request, "UPDATE_UNIT_HEAD_SUPPORT",
                        "Menetapkan sokongan Ketua Unit untuk " + staffName + " kepada "
                            + lookupUserName(con, unitHeadId),
                        "USER", staffId);
                }
                con.commit();
            } catch (SQLException | RuntimeException e) {
                try { con.rollback(); } catch (SQLException ignored) { }
                throw e;
            } finally {
                try { con.setAutoCommit(true); } catch (SQLException ignored) { }
            }
        }
        response.sendRedirect(request.getContextPath() + "/staff?success=unitHeadUpdated");
    }

    private void syncPendingUnitHeadSupport(Connection con, int staffId, Integer unitHeadId)
            throws SQLException {
        List<Integer> pendingLeaveIds = new ArrayList<>();
        try (PreparedStatement ps = con.prepareStatement("""
                SELECT id
                FROM leave_applications
                WHERE user_id = ?
                  AND status IN ('PENDING', 'PENDING_HEAD', 'PENDING_ADMIN', 'PENDING_MANAGEMENT')
                FOR UPDATE
                """)) {
            ps.setInt(1, staffId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) pendingLeaveIds.add(rs.getInt("id"));
            }
        }

        for (Integer leaveId : pendingLeaveIds) {
            try (PreparedStatement ps = con.prepareStatement("""
                    UPDATE leave_approvals
                    SET decision = 'CANCELLED',
                        remarks = 'Penugasan Ketua Unit telah dikemas kini.',
                        decision_date = CURRENT_TIMESTAMP
                    WHERE leave_id = ?
                      AND approval_level = 'ADMINISTRATION'
                      AND decision = 'PENDING'
                    """)) {
                ps.setInt(1, leaveId);
                ps.executeUpdate();
            }

            String status = unitHeadId == null ? "PENDING_ADMIN" : "PENDING_HEAD";
            try (PreparedStatement ps = con.prepareStatement(
                    "UPDATE leave_applications SET status = ? WHERE id = ?")) {
                ps.setString(1, status);
                ps.setInt(2, leaveId);
                ps.executeUpdate();
            }

            if (unitHeadId != null) {
                try (PreparedStatement ps = con.prepareStatement("""
                        INSERT INTO leave_approvals
                            (leave_id, approver_id, approval_level, decision, remarks, decision_date)
                        VALUES (?, ?, 'ADMINISTRATION', 'PENDING', NULL, NULL)
                        """)) {
                    ps.setInt(1, leaveId);
                    ps.setInt(2, unitHeadId);
                    ps.executeUpdate();
                }
            }
        }
    }

    private boolean isValidUnitHead(Connection con, int unitHeadId, String department)
            throws SQLException {
        String sql = "SELECT id FROM users WHERE id = ? AND can_be_unit_head = 1 AND department = ? AND is_active = 1 LIMIT 1";
        try (PreparedStatement ps = con.prepareStatement(sql)) {
            ps.setInt(1, unitHeadId);
            ps.setString(2, department);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next();
            }
        }
    }

    private void updateUserPermissions(HttpServletRequest request, HttpServletResponse response)
            throws SQLException, IOException {
        Integer userId = parsePositiveInteger(request.getParameter("id"));
        if (userId == null) {
            response.sendRedirect(request.getContextPath() + "/staff?error=notFound");
            return;
        }

        boolean unitHead = "1".equals(request.getParameter("canBeUnitHead"));
        boolean leaveApprover = "1".equals(request.getParameter("canBeLeaveApprover"));
        try (Connection con = DBConnection.getConnection()) {
            con.setAutoCommit(false);
            try (PreparedStatement ps = con.prepareStatement("""
                    UPDATE users
                    SET can_be_unit_head = ?, can_be_leave_approver = ?
                    WHERE id = ? AND is_active = 1
                    """)) {
                ps.setBoolean(1, unitHead);
                ps.setBoolean(2, leaveApprover);
                ps.setInt(3, userId);
                if (ps.executeUpdate() != 1) {
                    con.rollback();
                    response.sendRedirect(request.getContextPath() + "/staff?error=notFound");
                    return;
                }
                if (!unitHead) {
                    try (PreparedStatement clear = con.prepareStatement(
                            "UPDATE users SET hod_id = NULL WHERE hod_id = ?")) {
                        clear.setInt(1, userId);
                        clear.executeUpdate();
                    }
                    try (PreparedStatement clear = con.prepareStatement(
                            "UPDATE users SET backup_hod_id = NULL WHERE backup_hod_id = ?")) {
                        clear.setInt(1, userId);
                        clear.executeUpdate();
                    }
                }
                if (!leaveApprover) {
                    try (PreparedStatement clear = con.prepareStatement(
                            "UPDATE users SET leave_approver_id = NULL WHERE leave_approver_id = ?")) {
                        clear.setInt(1, userId);
                        clear.executeUpdate();
                    }
                    try (PreparedStatement clear = con.prepareStatement(
                            "UPDATE users SET backup_leave_approver_id = NULL WHERE backup_leave_approver_id = ?")) {
                        clear.setInt(1, userId);
                        clear.executeUpdate();
                    }
                }
                ActivityLogUtil.log(con, request, "UPDATE_STAFF_PERMISSIONS",
                        "Mengemaskini kelayakan Ketua Unit: " + unitHead
                                + "; Pegawai Semakan Cuti: " + leaveApprover,
                        "USER", userId);
                con.commit();
            } catch (SQLException | RuntimeException e) {
                try { con.rollback(); } catch (SQLException ignored) { }
                throw e;
            } finally {
                try { con.setAutoCommit(true); } catch (SQLException ignored) { }
            }
        }
        response.sendRedirect(request.getContextPath() + "/staff?success=permissionsUpdated");
    }

    private void updateRoleEligibility(HttpServletRequest request, HttpServletResponse response)
            throws SQLException, IOException {
        List<Integer> unitHeadIds = parsePositiveIds(request.getParameterValues("unitHeadIds"));
        List<Integer> leaveApproverIds = parsePositiveIds(request.getParameterValues("leaveApproverIds"));
        try (Connection con = DBConnection.getConnection()) {
            con.setAutoCommit(false);
            try {
                updateEligibilityColumn(con, "can_be_unit_head", "hod_id", "backup_hod_id", unitHeadIds);
                updateEligibilityColumn(con, "can_be_leave_approver", "leave_approver_id", "backup_leave_approver_id", leaveApproverIds);
                ActivityLogUtil.log(con, request, "UPDATE_STAFF_ROLE_ELIGIBILITY",
                        "Mengemaskini senarai Ketua Unit (" + unitHeadIds.size() + ") dan Pegawai Semakan Cuti (" + leaveApproverIds.size() + ").",
                        "USER", null);
                con.commit();
            } catch (SQLException | RuntimeException e) {
                try { con.rollback(); } catch (SQLException ignored) { }
                throw e;
            } finally {
                try { con.setAutoCommit(true); } catch (SQLException ignored) { }
            }
        }
        response.sendRedirect(request.getContextPath() + "/staff?success=permissionsUpdated");
    }

    private List<Integer> parsePositiveIds(String[] values) {
        List<Integer> ids = new ArrayList<>();
        if (values == null) return ids;
        for (String value : values) {
            Integer id = parsePositiveInteger(value);
            if (id != null && !ids.contains(id)) ids.add(id);
        }
        return ids;
    }

    private void updateEligibilityColumn(Connection con, String eligibilityColumn, String primaryAssignmentColumn,
            String backupAssignmentColumn, List<Integer> selectedIds) throws SQLException {
        String placeholders = String.join(",", java.util.Collections.nCopies(selectedIds.size(), "?"));
        String notIn = selectedIds.isEmpty() ? "" : " AND id NOT IN (" + placeholders + ")";
        try (PreparedStatement ps = con.prepareStatement(
                "UPDATE users SET " + eligibilityColumn + " = 0 WHERE is_active = 1" + notIn)) {
            for (int i = 0; i < selectedIds.size(); i++) ps.setInt(i + 1, selectedIds.get(i));
            ps.executeUpdate();
        }
        if (!selectedIds.isEmpty()) {
            try (PreparedStatement ps = con.prepareStatement(
                    "UPDATE users SET " + eligibilityColumn + " = 1 WHERE is_active = 1 AND id IN (" + placeholders + ")")) {
                for (int i = 0; i < selectedIds.size(); i++) ps.setInt(i + 1, selectedIds.get(i));
                ps.executeUpdate();
            }
        }
        String clearNotIn = selectedIds.isEmpty() ? "" : " AND " + primaryAssignmentColumn + " NOT IN (" + placeholders + ")";
        try (PreparedStatement ps = con.prepareStatement(
                "UPDATE users SET " + primaryAssignmentColumn + " = NULL WHERE " + primaryAssignmentColumn + " IS NOT NULL" + clearNotIn)) {
            for (int i = 0; i < selectedIds.size(); i++) ps.setInt(i + 1, selectedIds.get(i));
            ps.executeUpdate();
        }
        clearNotIn = selectedIds.isEmpty() ? "" : " AND " + backupAssignmentColumn + " NOT IN (" + placeholders + ")";
        try (PreparedStatement ps = con.prepareStatement(
                "UPDATE users SET " + backupAssignmentColumn + " = NULL WHERE " + backupAssignmentColumn + " IS NOT NULL" + clearNotIn)) {
            for (int i = 0; i < selectedIds.size(); i++) ps.setInt(i + 1, selectedIds.get(i));
            ps.executeUpdate();
        }
    }

    private void setAppointmentDate(HttpServletRequest request, HttpServletResponse response)
            throws SQLException, IOException {
        Integer staffId = parsePositiveInteger(request.getParameter("id"));
        String rawDate = clean(request.getParameter("appointmentDate"));
        java.sql.Date appointmentDate = null;
        if (!rawDate.isBlank()) {
            try {
                appointmentDate = java.sql.Date.valueOf(LocalDate.parse(rawDate));
            } catch (RuntimeException e) {
                response.sendRedirect(request.getContextPath() + "/staff?error=invalidAppointmentDate");
                return;
            }
        }
        if (staffId == null) {
            response.sendRedirect(request.getContextPath() + "/staff?error=notFound");
            return;
        }
        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(
                 "UPDATE users SET appointment_date = ? WHERE id = ? AND is_active = 1 AND role IN ('STAFF','MANAGEMENT','HR')")) {
            if (appointmentDate == null) ps.setNull(1, Types.DATE);
            else ps.setDate(1, appointmentDate);
            ps.setInt(2, staffId);
            if (ps.executeUpdate() != 1) {
                response.sendRedirect(request.getContextPath() + "/staff?error=notFound");
                return;
            }
        }
        response.sendRedirect(request.getContextPath() + "/staff?success=appointmentDateUpdated");
    }

    private void saveDepartment(HttpServletRequest request, HttpServletResponse response, boolean update)
            throws SQLException, IOException {
        String departmentName = clean(request.getParameter("departmentName")).trim();
        Integer departmentId = update ? parsePositiveInteger(request.getParameter("departmentId")) : null;
        if (departmentName.isBlank() || departmentName.length() > 100 || (update && departmentId == null)) {
            response.sendRedirect(request.getContextPath() + "/staff?error=invalidDepartmentName");
            return;
        }
        try (Connection con = DBConnection.getConnection()) {
            con.setAutoCommit(false);
            try {
                String duplicateSql = "SELECT department_id FROM departments WHERE LOWER(TRIM(department_name)) = LOWER(?)"
                    + (update ? " AND department_id <> ?" : "") + " LIMIT 1";
                try (PreparedStatement ps = con.prepareStatement(duplicateSql)) {
                    ps.setString(1, departmentName);
                    if (update) ps.setInt(2, departmentId);
                    try (ResultSet rs = ps.executeQuery()) {
                        if (rs.next()) {
                            con.rollback();
                            response.sendRedirect(request.getContextPath() + "/staff?error=duplicateDepartment");
                            return;
                        }
                    }
                }

                String oldName = null;
                if (update) {
                    try (PreparedStatement ps = con.prepareStatement(
                            "SELECT department_name FROM departments WHERE department_id = ? FOR UPDATE")) {
                        ps.setInt(1, departmentId);
                        try (ResultSet rs = ps.executeQuery()) {
                            if (!rs.next()) {
                                con.rollback();
                                response.sendRedirect(request.getContextPath() + "/staff?error=departmentNotFound");
                                return;
                            }
                            oldName = rs.getString("department_name");
                        }
                    }
                    try (PreparedStatement ps = con.prepareStatement(
                            "UPDATE departments SET department_name = ? WHERE department_id = ?")) {
                        ps.setString(1, departmentName);
                        ps.setInt(2, departmentId);
                        ps.executeUpdate();
                    }
                    if (oldName != null && !oldName.equals(departmentName)) {
                        try (PreparedStatement ps = con.prepareStatement(
                                "UPDATE users SET department = ? WHERE department = ?")) {
                            ps.setString(1, departmentName);
                            ps.setString(2, oldName);
                            ps.executeUpdate();
                        }
                        try (PreparedStatement ps = con.prepareStatement(
                                "UPDATE announcements SET target_department = ? WHERE target_department = ?")) {
                            ps.setString(1, departmentName);
                            ps.setString(2, oldName);
                            ps.executeUpdate();
                        }
                    }
                    ActivityLogUtil.log(con, request, "UPDATE_DEPARTMENT",
                        "Mengemas kini jabatan " + oldName + " kepada " + departmentName,
                        "DEPARTMENT", departmentId);
                } else {
                    try (PreparedStatement ps = con.prepareStatement(
                            "INSERT INTO departments (department_name) VALUES (?)", Statement.RETURN_GENERATED_KEYS)) {
                        ps.setString(1, departmentName);
                        ps.executeUpdate();
                        try (ResultSet keys = ps.getGeneratedKeys()) {
                            if (keys.next()) departmentId = keys.getInt(1);
                        }
                    }
                    ActivityLogUtil.log(con, request, "ADD_DEPARTMENT",
                        "Menambah jabatan " + departmentName, "DEPARTMENT", departmentId);
                }
                con.commit();
            } catch (SQLException | RuntimeException e) {
                try { con.rollback(); } catch (SQLException ignored) { }
                throw e;
            } finally {
                try { con.setAutoCommit(true); } catch (SQLException ignored) { }
            }
        }
        response.sendRedirect(request.getContextPath() + "/staff?success=departmentUpdated");
    }

    private void deleteDepartment(HttpServletRequest request, HttpServletResponse response)
            throws SQLException, IOException {
        Integer departmentId = parsePositiveInteger(request.getParameter("departmentId"));
        if (departmentId == null) {
            response.sendRedirect(request.getContextPath() + "/staff?error=departmentNotFound");
            return;
        }
        try (Connection con = DBConnection.getConnection()) {
            con.setAutoCommit(false);
            try {
                String departmentName;
                try (PreparedStatement ps = con.prepareStatement(
                        "SELECT department_name FROM departments WHERE department_id = ? FOR UPDATE")) {
                    ps.setInt(1, departmentId);
                    try (ResultSet rs = ps.executeQuery()) {
                        if (!rs.next()) {
                            con.rollback();
                            response.sendRedirect(request.getContextPath() + "/staff?error=departmentNotFound");
                            return;
                        }
                        departmentName = rs.getString("department_name");
                    }
                }
                try (PreparedStatement ps = con.prepareStatement(
                        "SELECT COUNT(*) FROM users WHERE department = ?")) {
                    ps.setString(1, departmentName);
                    try (ResultSet rs = ps.executeQuery()) {
                        if (rs.next() && rs.getInt(1) > 0) {
                            con.rollback();
                            response.sendRedirect(request.getContextPath() + "/staff?error=departmentInUse");
                            return;
                        }
                    }
                }
                try (PreparedStatement ps = con.prepareStatement(
                        "UPDATE announcements SET target_department = NULL WHERE target_department = ?")) {
                    ps.setString(1, departmentName);
                    ps.executeUpdate();
                }
                try (PreparedStatement ps = con.prepareStatement(
                        "DELETE FROM departments WHERE department_id = ?")) {
                    ps.setInt(1, departmentId);
                    ps.executeUpdate();
                }
                ActivityLogUtil.log(con, request, "DELETE_DEPARTMENT",
                    "Memadam jabatan " + departmentName, "DEPARTMENT", departmentId);
                con.commit();
            } catch (SQLException | RuntimeException e) {
                try { con.rollback(); } catch (SQLException ignored) { }
                throw e;
            } finally {
                try { con.setAutoCommit(true); } catch (SQLException ignored) { }
            }
        }
        response.sendRedirect(request.getContextPath() + "/staff?success=departmentDeleted");
    }

    private String lookupUserName(Connection con, Integer id) throws SQLException {
        if (id == null) return "Tiada";
        try (PreparedStatement ps = con.prepareStatement("SELECT name FROM users WHERE id = ?")) {
            ps.setInt(1, id);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? rs.getString("name") : "Tidak diketahui";
            }
        }
    }

    private boolean isValidLeaveApprover(Connection con, int approverId, String department)
            throws SQLException {
        String sql = """
            SELECT id
            FROM users
            WHERE id = ?
              AND is_active = 1
              AND (
                    can_be_leave_approver = 1
              )
            LIMIT 1
        """;
        try (PreparedStatement ps = con.prepareStatement(sql)) {
            ps.setInt(1, approverId);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next();
            }
        }
    }


    // =========================================================
    // RESET TEMPORARY PASSWORD
    // =========================================================

    private void resetTemporaryPassword(
            HttpServletRequest request,
            HttpServletResponse response)
            throws SQLException, IOException {

        int userId;

        try {
            userId = Integer.parseInt(
                clean(request.getParameter("id"))
            );
            if (userId <= 0) throw new NumberFormatException();
        } catch (NumberFormatException e) {
            redirectError(request, response, "notFound");
            return;
        }

        String email;
        String name;
        String role;
        String temporaryPassword = generateTemporaryPassword();

        try (Connection con = DBConnection.getConnection()) {
            con.setAutoCommit(false);
            try {
                String sql = """
                    SELECT email, name, role
                    FROM users
                    WHERE id = ? AND is_active = 1
                    FOR UPDATE
                """;

                try (PreparedStatement ps = con.prepareStatement(sql)) {
                    ps.setInt(1, userId);
                    try (ResultSet rs = ps.executeQuery()) {
                        if (!rs.next() || "HR".equalsIgnoreCase(rs.getString("role"))) {
                            con.rollback();
                            redirectError(request, response, "notFound");
                            return;
                        }
                        email = rs.getString("email");
                        name = rs.getString("name");
                        role = rs.getString("role");
                    }
                }

                String updateSql = """
                    UPDATE users
                    SET password = ?, force_password_change = 1
                    WHERE id = ?
                """;
                try (PreparedStatement ps = con.prepareStatement(updateSql)) {
                    ps.setString(1, PasswordUtil.hash(temporaryPassword));
                    ps.setInt(2, userId);
                    if (ps.executeUpdate() != 1) {
                        throw new SQLException("Kata laluan sementara tidak dapat ditetapkan.");
                    }
                }

                ActivityLogUtil.log(
                    con,
                    request,
                    "RESET_TEMP_PASSWORD",
                    "Menetapkan semula kata laluan sementara untuk: " + name + " (" + role + ")",
                    "USER",
                    userId
                );
                con.commit();
            } catch (SQLException | RuntimeException e) {
                try { con.rollback(); } catch (SQLException ignored) { }
                throw e;
            } finally {
                try { con.setAutoCommit(true); } catch (SQLException ignored) { }
            }
        }

        HttpSession session = request.getSession(false);
        if (session != null) {
            session.setAttribute("temporaryPassword", temporaryPassword);
            session.setAttribute("temporaryEmail", email);
            session.setAttribute("temporaryPasswordReset", Boolean.TRUE);
        }

        response.sendRedirect(request.getContextPath() + "/staff?success=passwordReset");
    }


    // =========================================================
    // ADD USER
    // =========================================================

    private void addUser(
            HttpServletRequest request,
            HttpServletResponse response)
            throws SQLException, IOException {


        String name =
            clean(
                request.getParameter(
                    "name"
                )
            );


        String position =
            clean(
                request.getParameter(
                    "position"
                )
            );


        String email =
            clean(
                request.getParameter(
                    "email"
                )
            ).toLowerCase();


        String role =
            normalizeRole(
                request.getParameter(
                    "role"
                )
            );


        String department =
            normalizeDepartment(
                request.getParameter(
                    "department"
                )
            );


        Integer hodId =
            parsePositiveInteger(
                request.getParameter(
                    "hodId"
                )
            );


        // =====================================================
        // BASIC VALIDATION
        // =====================================================

        if (
            name.isBlank()
            ||
            position.isBlank()
            ||
            email.isBlank()
        ) {


            redirectError(
                request,
                response,
                "invalid"
            );


            return;
        }


        if (
            name.length() > 120
        ) {


            redirectError(
                request,
                response,
                "nameLength"
            );


            return;
        }


        if (
            position.length() > 150
        ) {


            redirectError(
                request,
                response,
                "positionLength"
            );


            return;
        }


        if (
            email.length() > 160
            ||
            !isBasicEmailValid(
                email
            )
        ) {


            redirectError(
                request,
                response,
                "invalidEmail"
            );


            return;
        }


        if (
            role == null
            || !List.of("STAFF", "HR", "MANAGEMENT").contains(role)
        ) {


            redirectError(
                request,
                response,
                "invalidRole"
            );


            return;
        }


        // =====================================================
        // Department is optional for every account role.
        if (!"STAFF".equals(role)) hodId = null;

        Connection con =
            null;


        try {


            con =
                DBConnection
                    .getConnection();


            con.setAutoCommit(
                false
            );

            if (department != null && !departmentExists(con, department)) {
                con.rollback();
                redirectError(request, response, "invalidDepartment");
                return;
            }


            // =================================================
            // VALIDATE OPTIONAL HOD
            // =================================================

            if (
                "STAFF".equals(
                    role
                )
                &&
                hodId != null
                &&
                !isValidUnitHead(
                    con,
                    hodId,
                    department
                )
            ) {


                con.rollback();


                redirectError(
                    request,
                    response,
                    "invalidHod"
                );


                return;
            }


            // =================================================
            // EMAIL EXISTS
            // =================================================

            if (
                emailExists(
                    con,
                    email,
                    null
                )
            ) {


                con.rollback();


                redirectError(
                    request,
                    response,
                    "emailExists"
                );


                return;
            }


            // =================================================
            // TEMP PASSWORD
            // =================================================

            String temporaryPassword =
                generateTemporaryPassword();


            // =================================================
            // INSERT USER
            // =================================================

            String sql = """

                INSERT INTO users
                (
                    name,
                    position,
                    email,
                    password,
                    role,
                    department,
                    hod_id,
                    force_password_change
                )

                VALUES
                (
                    ?,
                    ?,
                    ?,
                    ?,
                    ?,
                    ?,
                    ?,
                    1
                )

            """;


            int newUserId;


            try (
                PreparedStatement ps =
                    con.prepareStatement(
                        sql,
                        Statement.RETURN_GENERATED_KEYS
                    )
            ) {


                ps.setString(
                    1,
                    name
                );


                ps.setString(
                    2,
                    position
                );


                ps.setString(
                    3,
                    email
                );


                ps.setString(
                    4,
                    PasswordUtil.hash(
                        temporaryPassword
                    )
                );


                ps.setString(
                    5,
                    role
                );


                setNullableString(
                    ps,
                    6,
                    department
                );


                setNullableInteger(
                    ps,
                    7,
                    hodId
                );


                int inserted =
                    ps.executeUpdate();


                if (
                    inserted != 1
                ) {


                    throw new SQLException(
                        "Akaun pengguna tidak dapat dicipta."
                    );
                }


                try (
                    ResultSet keys =
                        ps.getGeneratedKeys()
                ) {


                    if (!keys.next()) {


                        throw new SQLException(
                            "ID pengguna baharu tidak dapat diperoleh."
                        );
                    }


                    newUserId =
                        keys.getInt(1);
                }
            }


            // =================================================
            // CREATE DEFAULT LEAVE QUOTAS
            // =================================================
            createInitialLeaveBalances(
                con,
                newUserId,
                Year.now().getValue()
            );


            // =================================================
            // AUDIT TRAIL
            //
            // Temporary password dan password hash TIDAK
            // dimasukkan ke dalam Audit Trail.
            // =================================================

            ActivityLogUtil.log(
                con,
                request,
                "ADD_USER",
                "Menambah akaun pengguna: "
                    + name
                    + " ("
                    + role
                    + ")",
                "USER",
                newUserId
            );


            // =================================================
            // COMMIT
            // =================================================

            con.commit();


            // =================================================
            // SAVE TEMP PASSWORD IN SESSION
            // =================================================

            HttpSession session =
                request.getSession(false);


            if (session != null) {


                session.setAttribute(
                    "temporaryPassword",
                    temporaryPassword
                );


                session.setAttribute(
                    "temporaryEmail",
                    email
                );

                session.removeAttribute(
                    "temporaryPasswordReset"
                );
            }


        } catch (SQLException e) {


            if (con != null) {


                try {

                    con.rollback();

                } catch (
                    SQLException ignored
                ) {
                }
            }


            throw e;


        } finally {


            if (con != null) {


                try {

                    con.setAutoCommit(
                        true
                    );

                } catch (
                    SQLException ignored
                ) {
                }


                try {

                    con.close();

                } catch (
                    SQLException ignored
                ) {
                }
            }
        }


        response.sendRedirect(
            request.getContextPath()
            + "/staff?success=added"
        );
    }


    // =========================================================
    // CREATE INITIAL LEAVE BALANCES
    // =========================================================

    private void createInitialLeaveBalances(
            Connection con,
            int userId,
            int year)
            throws SQLException {

        // Cuti Tahunan ialah master balance untuk
        // Cuti Tahunan + Cuti Kecemasan.
        // Row Cuti Kecemasan kekal 0 supaya quota tidak berganda.
        // Carry forward hanya disimpan pada row Cuti Tahunan.
        //
        // ON DUPLICATE KEY tidak reset data sedia ada kerana method
        // ini turut dipanggil semasa Edit User.

        String sql = """

            INSERT INTO leave_balances
            (
                user_id,
                leave_type_id,
                leave_year,
                entitlement,
                carry_forward_days,
                carry_forward_used,
                used_days,
                remaining_days
            )

            SELECT
                ?,
                lt.leave_type_id,
                ?,

                CASE
                    WHEN TRIM(LOWER(lt.leave_type_name)) = 'cuti tahunan'
                        THEN ?
                    WHEN TRIM(LOWER(lt.leave_type_name)) = 'cuti kecemasan'
                        THEN 0
                    WHEN TRIM(LOWER(lt.leave_type_name)) = 'cuti sakit'
                        THEN ?
                    WHEN TRIM(LOWER(lt.leave_type_name)) = 'cuti bersalin'
                        THEN ?
                    WHEN TRIM(LOWER(lt.leave_type_name)) = 'cuti kahwin'
                        THEN ?
                    WHEN TRIM(LOWER(lt.leave_type_name)) = 'cuti ihsan'
                        THEN ?
                    ELSE 0
                END,

                0,
                0,
                0,

                CASE
                    WHEN TRIM(LOWER(lt.leave_type_name)) = 'cuti tahunan'
                        THEN ?
                    WHEN TRIM(LOWER(lt.leave_type_name)) = 'cuti kecemasan'
                        THEN 0
                    WHEN TRIM(LOWER(lt.leave_type_name)) = 'cuti sakit'
                        THEN ?
                    WHEN TRIM(LOWER(lt.leave_type_name)) = 'cuti bersalin'
                        THEN ?
                    WHEN TRIM(LOWER(lt.leave_type_name)) = 'cuti kahwin'
                        THEN ?
                    WHEN TRIM(LOWER(lt.leave_type_name)) = 'cuti ihsan'
                        THEN ?
                    ELSE 0
                END

            FROM leave_types lt

            WHERE lt.is_active = 1
              AND TRIM(LOWER(lt.leave_type_name)) IN
              (
                  'cuti tahunan',
                  'cuti kecemasan',
                  'cuti sakit',
                  'cuti bersalin',
                  'cuti kahwin',
                  'cuti ihsan'
              )

            ON DUPLICATE KEY UPDATE
                user_id = VALUES(user_id)

        """;

        try (
            PreparedStatement ps =
                con.prepareStatement(sql)
        ) {

            int index = 1;

            ps.setInt(index++, userId);
            ps.setInt(index++, year);

            // ENTITLEMENT
            ps.setInt(index++, DEFAULT_SHARED_ANNUAL_EMERGENCY);
            ps.setInt(index++, DEFAULT_MEDICAL_LEAVE);
            ps.setInt(index++, DEFAULT_MATERNITY_LEAVE);
            ps.setInt(index++, DEFAULT_MARRIAGE_LEAVE);
            ps.setInt(index++, DEFAULT_COMPASSIONATE_LEAVE);

            // REMAINING
            ps.setInt(index++, DEFAULT_SHARED_ANNUAL_EMERGENCY);
            ps.setInt(index++, DEFAULT_MEDICAL_LEAVE);
            ps.setInt(index++, DEFAULT_MATERNITY_LEAVE);
            ps.setInt(index++, DEFAULT_MARRIAGE_LEAVE);
            ps.setInt(index++, DEFAULT_COMPASSIONATE_LEAVE);

            ps.executeUpdate();
        }
    }


    // =========================================================
    // EDIT USER
    // =========================================================

    private void editUser(
            HttpServletRequest request,
            HttpServletResponse response)
            throws SQLException, IOException {


        Integer id =
            parsePositiveInteger(
                request.getParameter(
                    "id"
                )
            );


        String name =
            clean(
                request.getParameter(
                    "name"
                )
            );


        String position =
            clean(
                request.getParameter(
                    "position"
                )
            );


        String email =
            clean(
                request.getParameter(
                    "email"
                )
            ).toLowerCase();


        String role =
            normalizeRole(
                request.getParameter(
                    "role"
                )
            );


        String department =
            normalizeDepartment(
                request.getParameter(
                    "department"
                )
            );


        Integer hodId =
            parsePositiveInteger(
                request.getParameter(
                    "hodId"
                )
            );


        // =====================================================
        // VALIDATION
        // =====================================================

        if (
            id == null
            ||
            name.isBlank()
            ||
            position.isBlank()
            ||
            email.isBlank()
        ) {


            redirectError(
                request,
                response,
                "invalid"
            );


            return;
        }


        if (
            name.length() > 120
        ) {


            redirectError(
                request,
                response,
                "nameLength"
            );


            return;
        }


        if (
            position.length() > 150
        ) {


            redirectError(
                request,
                response,
                "positionLength"
            );


            return;
        }


        if (
            email.length() > 160
            ||
            !isBasicEmailValid(
                email
            )
        ) {


            redirectError(
                request,
                response,
                "invalidEmail"
            );


            return;
        }


        if (
            role == null
            || !List.of("STAFF", "HR", "MANAGEMENT").contains(role)
        ) {


            redirectError(
                request,
                response,
                "invalidRole"
            );


            return;
        }


        Integer currentUserId =
            getCurrentUserId(
                request
            );


        if (
            currentUserId == null
        ) {


            response.sendRedirect(
                request.getContextPath()
                + "/"
            );


            return;
        }


        if (
            id.equals(
                currentUserId
            )
            &&
            !"HR".equals(
                role
            )
        ) {


            redirectError(
                request,
                response,
                "selfRole"
            );


            return;
        }


        // =====================================================
        // Department is optional for every account role.
        if (!"STAFF".equals(role)) hodId = null;

        Connection con =
            null;


        try {


            con =
                DBConnection
                    .getConnection();


            con.setAutoCommit(
                false
            );

            if (department != null && !departmentExists(con, department)) {
                con.rollback();
                redirectError(request, response, "invalidDepartment");
                return;
            }


            // =================================================
            // GET EXISTING USER
            //
            // Data lama diambil supaya Audit Trail boleh
            // menerangkan perubahan penting.
            // =================================================

            String currentUserSql = """

                SELECT
                    name,
                    position,
                    email,
                    role,
                    department,
                    hod_id,
                    backup_hod_id

                FROM users

                WHERE id = ?

                FOR UPDATE

            """;


            String oldName;
            String oldPosition;
            String oldEmail;
            String oldRole;
            String oldDepartment;
            Integer oldHodId;
            Integer oldBackupHodId;


            try (
                PreparedStatement ps =
                    con.prepareStatement(
                        currentUserSql
                    )
            ) {


                ps.setInt(
                    1,
                    id
                );


                try (
                    ResultSet rs =
                        ps.executeQuery()
                ) {


                    if (!rs.next()) {


                        con.rollback();


                        redirectError(
                            request,
                            response,
                            "notFound"
                        );


                        return;
                    }


                    oldName =
                        rs.getString(
                            "name"
                        );


                    oldPosition =
                        rs.getString(
                            "position"
                        );


                    oldEmail =
                        rs.getString(
                            "email"
                        );


                    oldRole =
                        rs.getString(
                            "role"
                        );


                    oldDepartment =
                        rs.getString(
                            "department"
                        );


                    int oldHodValue =
                        rs.getInt(
                            "hod_id"
                        );


                    if (rs.wasNull()) {

                        oldHodId =
                            null;

                    } else {

                        oldHodId =
                            oldHodValue;
                    }

                    int oldBackupValue = rs.getInt("backup_hod_id");
                    oldBackupHodId = rs.wasNull() ? null : oldBackupValue;
                }
            }

            Integer backupHodId =
                sameText(oldDepartment, department) ? oldBackupHodId : null;

            // =================================================
            // VALIDATE OPTIONAL HOD
            // =================================================

            if (
                "STAFF".equals(
                    role
                )
                &&
                hodId != null
                &&
                !isValidUnitHead(
                    con,
                    hodId,
                    department
                )
            ) {


                con.rollback();


                redirectError(
                    request,
                    response,
                    "invalidHod"
                );


                return;
            }


            // =================================================
            // EMAIL EXISTS
            // =================================================

            if (
                emailExists(
                    con,
                    email,
                    id
                )
            ) {


                con.rollback();


                redirectError(
                    request,
                    response,
                    "emailExists"
                );


                return;
            }


            // =================================================
            // UPDATE USER
            // =================================================

            String updateSql = """

                UPDATE users

                SET
                    name = ?,
                    position = ?,
                    email = ?,
                    role = ?,
                    department = ?,
                    hod_id = ?,
                    backup_hod_id = ?

                WHERE id = ?

            """;


            try (
                PreparedStatement ps =
                    con.prepareStatement(
                        updateSql
                    )
            ) {


                ps.setString(
                    1,
                    name
                );


                ps.setString(
                    2,
                    position
                );


                ps.setString(
                    3,
                    email
                );


                ps.setString(
                    4,
                    role
                );


                setNullableString(
                    ps,
                    5,
                    department
                );


                setNullableInteger(
                    ps,
                    6,
                    hodId
                );

                setNullableInteger(ps, 7, backupHodId);


                ps.setInt(
                    8,
                    id
                );


                int updated =
                    ps.executeUpdate();


                if (
                    updated != 1
                ) {


                    throw new SQLException(
                        "Maklumat pengguna tidak dapat dikemas kini."
                    );
                }
            }


            // =================================================
            // ENSURE QUOTA ROWS EXIST
            // =================================================

            createInitialLeaveBalances(
                con,
                id,
                Year.now().getValue()
            );


            // =================================================
            // BUILD AUDIT DESCRIPTION
            // =================================================

            StringBuilder changes =
                new StringBuilder();


            if (
                !sameText(
                    oldName,
                    name
                )
            ) {

                appendChange(
                    changes,
                    "Nama: "
                        + safeText(oldName)
                        + " → "
                        + safeText(name)
                );
            }


            if (
                !sameText(
                    oldPosition,
                    position
                )
            ) {

                appendChange(
                    changes,
                    "Jawatan: "
                        + safeText(oldPosition)
                        + " → "
                        + safeText(position)
                );
            }


            if (
                !sameText(
                    oldEmail,
                    email
                )
            ) {

                appendChange(
                    changes,
                    "E-mel: "
                        + safeText(oldEmail)
                        + " → "
                        + safeText(email)
                );
            }


            if (
                !sameText(
                    oldRole,
                    role
                )
            ) {

                appendChange(
                    changes,
                    "Peranan: "
                        + safeText(oldRole)
                        + " → "
                        + safeText(role)
                );
            }


            if (
                !sameText(
                    oldDepartment,
                    department
                )
            ) {

                appendChange(
                    changes,
                    "Unit: "
                        + safeText(oldDepartment)
                        + " → "
                        + safeText(department)
                );
            }


            if (
                !sameInteger(
                    oldHodId,
                    hodId
                )
            ) {

                appendChange(
                    changes,
                    "Ketua Unit ID: "
                        + safeInteger(oldHodId)
                        + " → "
                        + safeInteger(hodId)
                );
            }


            String auditDescription =
                "Mengemaskini akaun pengguna: "
                + name
                + " ("
                + role
                + ")";


            if (
                changes.length() > 0
            ) {

                auditDescription +=
                    " — "
                    + changes;
            }


            // =================================================
            // AUDIT TRAIL
            // =================================================

            ActivityLogUtil.log(
                con,
                request,
                "EDIT_USER",
                auditDescription,
                "USER",
                id
            );


            // =================================================
            // COMMIT
            // =================================================

            con.commit();


        } catch (SQLException e) {


            if (con != null) {


                try {

                    con.rollback();

                } catch (
                    SQLException ignored
                ) {
                }
            }


            throw e;


        } finally {


            if (con != null) {


                try {

                    con.setAutoCommit(
                        true
                    );

                } catch (
                    SQLException ignored
                ) {
                }


                try {

                    con.close();

                } catch (
                    SQLException ignored
                ) {
                }
            }
        }


        response.sendRedirect(
            request.getContextPath()
            + "/staff?success=edited"
        );
    }


    // =========================================================
    // DELETE USER
    // =========================================================

    private void deleteUser(
            HttpServletRequest request,
            HttpServletResponse response)
            throws SQLException, IOException {


        Integer id =
            parsePositiveInteger(
                request.getParameter(
                    "id"
                )
            );


        if (
            id == null
        ) {


            redirectError(
                request,
                response,
                "invalid"
            );


            return;
        }


        Integer currentUserId =
            getCurrentUserId(
                request
            );


        if (
            currentUserId == null
        ) {


            response.sendRedirect(
                request.getContextPath()
                + "/"
            );


            return;
        }


        if (
            id.equals(
                currentUserId
            )
        ) {


            redirectError(
                request,
                response,
                "selfDelete"
            );


            return;
        }


        Connection con =
            null;


        try {


            con =
                DBConnection
                    .getConnection();


            con.setAutoCommit(
                false
            );


            // =================================================
            // GET TARGET USER
            //
            // Name + role mesti diambil sebelum DELETE untuk
            // digunakan dalam Audit Trail.
            // =================================================

            String targetSql = """

                SELECT
                    name,
                    role

                FROM users

                WHERE id = ?

                FOR UPDATE

            """;


            String targetName;
            String targetRole;


            try (
                PreparedStatement ps =
                    con.prepareStatement(
                        targetSql
                    )
            ) {


                ps.setInt(
                    1,
                    id
                );


                try (
                    ResultSet rs =
                        ps.executeQuery()
                ) {


                    if (!rs.next()) {


                        con.rollback();


                        redirectError(
                            request,
                            response,
                            "notFound"
                        );


                        return;
                    }


                    targetName =
                        rs.getString(
                            "name"
                        );


                    targetRole =
                        rs.getString(
                            "role"
                        );
                }
            }


            // =================================================
            // HR CANNOT BE DELETED
            // =================================================

            if (
                "HR".equalsIgnoreCase(
                    targetRole
                )
            ) {


                con.rollback();


                redirectError(
                    request,
                    response,
                    "cannotDeleteHR"
                );


                return;
            }


            try (PreparedStatement ps = con.prepareStatement(
                    "SELECT COUNT(*) FROM leave_approvals WHERE approver_id = ? AND decision = 'PENDING'")) {
                ps.setInt(1, id);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next() && rs.getInt(1) > 0) {
                        con.rollback();
                        redirectError(request, response, "pendingApprovals");
                        return;
                    }
                }
            }

            // Remove this account from current routing assignments while
            // keeping all completed application and approval history intact.
            try (PreparedStatement ps = con.prepareStatement("UPDATE users SET hod_id = NULL WHERE hod_id = ?")) {
                ps.setInt(1, id);
                ps.executeUpdate();
            }
            try (PreparedStatement ps = con.prepareStatement("UPDATE users SET backup_hod_id = NULL WHERE backup_hod_id = ?")) {
                ps.setInt(1, id);
                ps.executeUpdate();
            }
            try (PreparedStatement ps = con.prepareStatement("""
                    UPDATE users
                    SET leave_approver_id = CASE
                            WHEN leave_approver_id = ? THEN
                                CASE WHEN backup_leave_approver_id = ? THEN NULL ELSE backup_leave_approver_id END
                            ELSE leave_approver_id
                        END,
                        backup_leave_approver_id = CASE
                            WHEN backup_leave_approver_id = ? THEN NULL
                            ELSE backup_leave_approver_id
                        END
                    WHERE leave_approver_id = ? OR backup_leave_approver_id = ?
                    """)) {
                ps.setInt(1, id);
                ps.setInt(2, id);
                ps.setInt(3, id);
                ps.setInt(4, id);
                ps.setInt(5, id);
                ps.executeUpdate();
            }

            try (PreparedStatement ps = con.prepareStatement(
                    "UPDATE users SET is_active = 0 WHERE id = ? AND is_active = 1")) {
                ps.setInt(1, id);
                if (ps.executeUpdate() != 1) {
                    throw new SQLException("Akaun pengguna sudah tidak aktif.");
                }
            }


            // =================================================
            // AUDIT TRAIL
            //
            // Dibuat selepas DELETE tetapi sebelum COMMIT.
            // Jika Audit Trail gagal, DELETE turut rollback.
            // =================================================

            ActivityLogUtil.log(
                con,
                request,
                "DEACTIVATE_USER",
                "Menyahaktifkan akaun pengguna (rekod sejarah dikekalkan): "
                    + targetName
                    + " ("
                    + targetRole
                    + ")",
                "USER",
                id
            );


            // =================================================
            // COMMIT
            // =================================================

            con.commit();


        } catch (SQLException e) {


            if (con != null) {


                try {

                    con.rollback();

                } catch (
                    SQLException ignored
                ) {
                }
            }


            redirectError(
                request,
                response,
                "deleteReferenced"
            );


            return;


        } finally {


            if (con != null) {


                try {

                    con.setAutoCommit(
                        true
                    );

                } catch (
                    SQLException ignored
                ) {
                }


                try {

                    con.close();

                } catch (
                    SQLException ignored
                ) {
                }
            }
        }


        response.sendRedirect(
            request.getContextPath()
            + "/staff?success=deleted"
        );
    }

    private void restoreUser(HttpServletRequest request, HttpServletResponse response)
            throws SQLException, IOException {
        Integer id = parsePositiveInteger(request.getParameter("id"));
        if (id == null) {
            redirectError(request, response, "invalid");
            return;
        }
        Integer currentUserId = getCurrentUserId(request);
        if (id.equals(currentUserId)) {
            redirectError(request, response, "selfDelete");
            return;
        }

        try (Connection con = DBConnection.getConnection()) {
            con.setAutoCommit(false);
            try (PreparedStatement ps = con.prepareStatement(
                    "UPDATE users SET is_active = 1 WHERE id = ? AND role IN ('STAFF','MANAGEMENT')")) {
                ps.setInt(1, id);
                if (ps.executeUpdate() != 1) {
                    con.rollback();
                    redirectError(request, response, "notFound");
                    return;
                }
            }
            ActivityLogUtil.log(con, request, "RESTORE_USER", "Mengaktifkan semula akaun pengguna.", "USER", id);
            con.commit();
        } catch (SQLException e) {
            redirectError(request, response, "restoreFailed");
            return;
        }
        response.sendRedirect(request.getContextPath() + "/staff?success=restored");
    }


    // =========================================================
    // CHECK HR
    // =========================================================

    private boolean isHR(
            HttpServletRequest request) {


        HttpSession session =
            request.getSession(false);


        if (
            session == null
            ||
            session.getAttribute(
                "userId"
            ) == null
        ) {

            return false;
        }


        Object roleObject =
            session.getAttribute(
                "userRole"
            );


        if (
            roleObject == null
        ) {

            return false;
        }


        return
            "HR".equalsIgnoreCase(
                roleObject
                    .toString()
                    .trim()
            );
    }


    // =========================================================
    // CURRENT USER
    // =========================================================

    private Integer getCurrentUserId(
            HttpServletRequest request) {


        HttpSession session =
            request.getSession(false);


        if (
            session == null
            ||
            session.getAttribute(
                "userId"
            ) == null
        ) {

            return null;
        }


        try {


            int id =
                Integer.parseInt(
                    session
                        .getAttribute(
                            "userId"
                        )
                        .toString()
                );


            return
                id > 0
                    ? id
                    : null;


        } catch (
            NumberFormatException e
        ) {


            return null;
        }
    }


    // =========================================================
    // VALIDATE HOD
    // =========================================================

    private boolean isValidHodForDepartment(
            Connection con,
            Integer hodId,
            String department)
            throws SQLException {


        if (
            hodId == null
            ||
            department == null
        ) {

            return false;
        }


        String sql = """

            SELECT
                id

            FROM users

            WHERE id = ?
              AND can_be_unit_head = 1
              AND department = ?

            LIMIT 1

        """;


        try (
            PreparedStatement ps =
                con.prepareStatement(
                    sql
                )
        ) {


            ps.setInt(
                1,
                hodId
            );


            ps.setString(
                2,
                department
            );


            try (
                ResultSet rs =
                    ps.executeQuery()
            ) {


                return rs.next();
            }
        }
    }


    // =========================================================
    // EMAIL EXISTS
    // =========================================================

    private boolean emailExists(
            Connection con,
            String email,
            Integer excludeId)
            throws SQLException {


        String sql;


        if (
            excludeId == null
        ) {


            sql = """

                SELECT
                    id

                FROM users

                WHERE LOWER(email) =
                      LOWER(?)

                LIMIT 1

            """;


        } else {


            sql = """

                SELECT
                    id

                FROM users

                WHERE LOWER(email) =
                      LOWER(?)

                  AND id <> ?

                LIMIT 1

            """;
        }


        try (
            PreparedStatement ps =
                con.prepareStatement(
                    sql
                )
        ) {


            ps.setString(
                1,
                email
            );


            if (
                excludeId != null
            ) {


                ps.setInt(
                    2,
                    excludeId
                );
            }


            try (
                ResultSet rs =
                    ps.executeQuery()
            ) {


                return rs.next();
            }
        }
    }


    // =========================================================
    // NORMALIZE ROLE
    // =========================================================

    private String normalizeRole(
            String role) {


        if (
            role == null
            ||
            role.isBlank()
        ) {

            return null;
        }


        role =
            role
                .trim()
                .toUpperCase();


        switch (role) {


            case "STAFF":
            case "HR":
            case "MANAGEMENT":

                return role;

            case "HOD":
                return "STAFF";


            default:

                return null;
        }
    }


    // =========================================================
    // NORMALIZE DEPARTMENT
    // =========================================================

    private String normalizeDepartment(
            String department) {
        if (department == null || department.isBlank()) return null;
        String normalized = department.trim();
        return normalized.length() <= 120 ? normalized : null;
    }

    private boolean departmentExists(Connection con, String department) throws SQLException {
        if (department == null || department.isBlank()) return false;
        try (PreparedStatement ps = con.prepareStatement(
                "SELECT department_id FROM departments WHERE department_name = ? LIMIT 1")) {
            ps.setString(1, department);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next();
            }
        }
    }


    // =========================================================
    // EMAIL VALIDATION
    // =========================================================

    private boolean isBasicEmailValid(
            String email) {


        if (
            email == null
            ||
            email.isBlank()
        ) {

            return false;
        }


        int at =
            email.indexOf(
                '@'
            );


        int lastAt =
            email.lastIndexOf(
                '@'
            );


        int dot =
            email.lastIndexOf(
                '.'
            );


        return
            at > 0
            &&
            at == lastAt
            &&
            dot > at + 1
            &&
            dot < email.length() - 1
            &&
            !email.contains(
                " "
            );
    }


    // =========================================================
    // POSITIVE INTEGER
    // =========================================================

    private Integer parsePositiveInteger(
            String value) {


        if (
            value == null
            ||
            value.isBlank()
        ) {

            return null;
        }


        try {


            int number =
                Integer.parseInt(
                    value.trim()
                );


            return
                number > 0
                    ? number
                    : null;


        } catch (
            NumberFormatException e
        ) {


            return null;
        }
    }


    // =========================================================
    // NULLABLE STRING
    // =========================================================

    private void setNullableString(
            PreparedStatement ps,
            int index,
            String value)
            throws SQLException {


        if (
            value == null
            ||
            value.isBlank()
        ) {


            ps.setNull(
                index,
                Types.VARCHAR
            );


        } else {


            ps.setString(
                index,
                value.trim()
            );
        }
    }


    // =========================================================
    // NULLABLE INTEGER
    // =========================================================

    private void setNullableInteger(
            PreparedStatement ps,
            int index,
            Integer value)
            throws SQLException {


        if (
            value == null
        ) {


            ps.setNull(
                index,
                Types.INTEGER
            );


        } else {


            ps.setInt(
                index,
                value
            );
        }
    }


    // =========================================================
    // COMPARE TEXT
    // =========================================================

    private boolean sameText(
            String first,
            String second) {


        String firstValue =
            first == null
                ? ""
                : first.trim();


        String secondValue =
            second == null
                ? ""
                : second.trim();


        return
            firstValue.equalsIgnoreCase(
                secondValue
            );
    }


    // =========================================================
    // COMPARE INTEGER
    // =========================================================

    private boolean sameInteger(
            Integer first,
            Integer second) {


        if (
            first == null
            &&
            second == null
        ) {

            return true;
        }


        if (
            first == null
            ||
            second == null
        ) {

            return false;
        }


        return
            first.equals(
                second
            );
    }


    // =========================================================
    // SAFE TEXT FOR AUDIT
    // =========================================================

    private String safeText(
            String value) {


        if (
            value == null
            ||
            value.isBlank()
        ) {

            return "-";
        }


        return value.trim();
    }


    // =========================================================
    // SAFE INTEGER FOR AUDIT
    // =========================================================

    private String safeInteger(
            Integer value) {


        return
            value == null
                ? "-"
                : value.toString();
    }


    // =========================================================
    // APPEND AUDIT CHANGE
    // =========================================================

    private void appendChange(
            StringBuilder builder,
            String change) {


        if (
            builder.length() > 0
        ) {

            builder.append(
                "; "
            );
        }


        builder.append(
            change
        );
    }


    // =========================================================
    // CLEAN
    // =========================================================

    private String clean(
            String value) {


        return
            value == null
                ? ""
                : value.trim();
    }


    // =========================================================
    // ERROR REDIRECT
    // =========================================================

    private void redirectError(
            HttpServletRequest request,
            HttpServletResponse response,
            String error)
            throws IOException {


        response.sendRedirect(
            request.getContextPath()
            + "/staff?error="
            + error
        );
    }


    // =========================================================
    // TEMP PASSWORD
    // =========================================================

    private String generateTemporaryPassword() {


        StringBuilder password =
            new StringBuilder();


        for (
            int i = 0;
            i < 10;
            i++
        ) {


            password.append(
                TEMP_PASSWORD_CHARS.charAt(
                    RANDOM.nextInt(
                        TEMP_PASSWORD_CHARS.length()
                    )
                )
            );
        }


        return password.toString();
    }
}
