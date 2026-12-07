package com.leavehub;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;

import java.io.IOException;
import java.math.BigDecimal;
import java.sql.Connection;
import java.sql.Date;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

@WebServlet("/staff-activities")
public class StaffActivitiesServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp)
            throws ServletException, IOException {
        HttpSession session = req.getSession(false);
        if (session == null || session.getAttribute("userId") == null) {
            resp.sendRedirect(req.getContextPath() + "/");
            return;
        }
        int userId;
        try { userId = Integer.parseInt(String.valueOf(session.getAttribute("userId"))); }
        catch (NumberFormatException ex) { resp.sendError(401); return; }
        boolean admin = "HR".equalsIgnoreCase(String.valueOf(session.getAttribute("userRole")));

        try (Connection con = DBConnection.getConnection()) {
            if (admin) {
                req.setAttribute("staff", loadStaff(con));
                String search = clean(req.getParameter("q"));
                String filterType = clean(req.getParameter("filterType"));
                String filterStaff = clean(req.getParameter("filterStaff"));
                String dateFrom = validDate(clean(req.getParameter("dateFrom"))) ? clean(req.getParameter("dateFrom")) : "";
                String dateTo = validDate(clean(req.getParameter("dateTo"))) ? clean(req.getParameter("dateTo")) : "";
                if (!List.of("Workshop", "Training", "Seminar", "Conference", "Course", "Other").contains(filterType)) filterType = "";
                if (!filterStaff.isBlank()) {
                    try {
                        int filterStaffId = positiveId(filterStaff);
                        if (!isActiveStaff(con, filterStaffId)) filterStaff = "";
                        else filterStaff = String.valueOf(filterStaffId);
                    } catch (IllegalArgumentException ex) { filterStaff = ""; }
                }
                req.setAttribute("activities", loadActivities(con, search, filterType, filterStaff, dateFrom, dateTo));
                req.setAttribute("filterSearch", search);
                req.setAttribute("filterType", filterType);
                req.setAttribute("filterStaff", filterStaff);
                req.setAttribute("filterDateFrom", dateFrom);
                req.setAttribute("filterDateTo", dateTo);
                String editId = req.getParameter("edit");
                if (editId != null) {
                    int id = positiveId(editId);
                    req.setAttribute("editActivity", loadActivity(con, id));
                    req.setAttribute("selectedStaffIds", loadAttendeeIds(con, id));
                }
                req.getRequestDispatcher("/staff-activities-admin.jsp").forward(req, resp);
            } else {
                req.setAttribute("activities", loadStaffActivities(con, userId));
                req.getRequestDispatcher("/my-activities.jsp").forward(req, resp);
            }
        } catch (SQLException | IllegalArgumentException ex) {
            throw new ServletException("Unable to load staff activities.", ex);
        }
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp)
            throws ServletException, IOException {
        HttpSession session = req.getSession(false);
        if (session == null || session.getAttribute("userId") == null) {
            resp.sendRedirect(req.getContextPath() + "/"); return;
        }
        if (!"HR".equalsIgnoreCase(String.valueOf(session.getAttribute("userRole")))) {
            resp.sendError(HttpServletResponse.SC_FORBIDDEN); return;
        }
        req.setCharacterEncoding("UTF-8");
        String action = clean(req.getParameter("action"));
        try (Connection con = DBConnection.getConnection()) {
            con.setAutoCommit(false);
            try {
                if ("delete".equals(action)) {
                    int id = positiveId(req.getParameter("id"));
                    try (PreparedStatement ps = con.prepareStatement("DELETE FROM staff_activities WHERE id=?")) {
                        ps.setInt(1, id); if (ps.executeUpdate() == 0) throw new IllegalArgumentException("Activity not found.");
                    }
                    ActivityLogUtil.log(con, req, "DELETE_STAFF_ACTIVITY", "Aktiviti staf ID " + id + " telah dipadam.", "STAFF_ACTIVITY", id);
                } else if ("save".equals(action)) {
                    saveActivity(con, req, Integer.parseInt(String.valueOf(session.getAttribute("userId"))));
                } else throw new IllegalArgumentException("Tindakan tidak sah.");
                con.commit();
                session.setAttribute("activityMessage", "delete".equals(action)
                        ? "Aktiviti berjaya dipadam."
                        : "Rekod aktiviti berjaya disimpan.");
            } catch (IllegalArgumentException ex) {
                con.rollback();
                session.setAttribute("activityError", ex.getMessage() == null ? "Maklumat aktiviti tidak sah." : ex.getMessage());
            } catch (Exception ex) {
                con.rollback();
                session.setAttribute("activityError", "Aktiviti tidak dapat disimpan. Sila cuba lagi.");
            } finally { con.setAutoCommit(true); }
        } catch (SQLException ex) { throw new ServletException("Unable to save staff activity.", ex); }
        resp.sendRedirect(req.getContextPath() + "/staff-activities");
    }

    private void saveActivity(Connection con, HttpServletRequest req, int adminId) throws Exception {
        String title = required(req.getParameter("title"), "Nama aktiviti");
        String type = required(req.getParameter("type"), "Jenis aktiviti");
        String dateText = required(req.getParameter("activityDate"), "Tarikh aktiviti");
        Date activityDate;
        try { activityDate = Date.valueOf(dateText); }
        catch (IllegalArgumentException ex) { throw new IllegalArgumentException("Format tarikh aktiviti tidak sah."); }
        String location = clean(req.getParameter("location"));
        String organizer = clean(req.getParameter("organizer"));
        String description = clean(req.getParameter("description"));
        BigDecimal hours;
        try { String hoursText = clean(req.getParameter("hours")); hours = hoursText.isBlank() ? BigDecimal.ZERO : new BigDecimal(hoursText); }
        catch (NumberFormatException ex) { throw new IllegalArgumentException("Jumlah jam tidak sah."); }
        if (hours.compareTo(BigDecimal.ZERO) < 0 || hours.compareTo(new BigDecimal("999.99")) > 0)
            throw new IllegalArgumentException("Jam mesti 0 atau lebih dan tidak boleh melebihi 999.99.");
        String[] rawStaffIds = req.getParameterValues("staffIds");
        if (rawStaffIds == null || rawStaffIds.length == 0)
            throw new IllegalArgumentException("Pilih sekurang-kurangnya seorang pekerja.");
        List<Integer> staffIds = new ArrayList<>();
        for (String rawId : rawStaffIds) {
            int id = positiveId(rawId); if (!staffIds.contains(id)) staffIds.add(id);
        }
        validateActiveStaff(con, staffIds);

        int id = req.getParameter("id") == null || req.getParameter("id").isBlank()
                ? 0 : positiveId(req.getParameter("id"));
        boolean isNewActivity = id == 0;
        if (id == 0) {
            String sql = "INSERT INTO staff_activities (title,activity_type,activity_date,location,organizer,description,created_by) VALUES (?,?,?,?,?,?,?)";
            try (PreparedStatement ps = con.prepareStatement(sql, Statement.RETURN_GENERATED_KEYS)) {
                bindActivity(ps, title, type, activityDate, location, organizer, description);
                ps.setInt(7, adminId); ps.executeUpdate();
                try (ResultSet keys = ps.getGeneratedKeys()) { if (!keys.next()) throw new SQLException("Aktiviti tidak dapat diwujudkan."); id = keys.getInt(1); }
            }
        } else {
            String sql = "UPDATE staff_activities SET title=?,activity_type=?,activity_date=?,location=?,organizer=?,description=? WHERE id=?";
            try (PreparedStatement ps = con.prepareStatement(sql)) {
                bindActivity(ps, title, type, activityDate, location, organizer, description);
                ps.setInt(7, id); if (ps.executeUpdate() == 0) throw new IllegalArgumentException("Aktiviti tidak dijumpai.");
            }
            try (PreparedStatement ps = con.prepareStatement("DELETE FROM staff_activity_attendees WHERE activity_id=?")) {
                ps.setInt(1, id); ps.executeUpdate();
            }
        }
        try (PreparedStatement ps = con.prepareStatement("INSERT INTO staff_activity_attendees (activity_id,staff_id,hours) VALUES (?,?,?)")) {
            for (int staffId : staffIds) {
                ps.setInt(1, id); ps.setInt(2, staffId); ps.setBigDecimal(3, hours); ps.addBatch();
            }
            ps.executeBatch();
        }
        ActivityLogUtil.log(con, req, isNewActivity ? "ADD_STAFF_ACTIVITY" : "UPDATE_STAFF_ACTIVITY",
                "Aktiviti staf \"" + title + "\" " + (isNewActivity ? "telah direkodkan" : "telah dikemas kini")
                        + " untuk " + staffIds.size() + " orang pekerja.", "STAFF_ACTIVITY", id);
    }

    private void bindActivity(PreparedStatement ps, String title, String type, Date date,
            String location, String organizer, String description) throws SQLException {
        ps.setString(1, title); ps.setString(2, type); ps.setDate(3, date);
        ps.setString(4, nullable(location)); ps.setString(5, nullable(organizer)); ps.setString(6, nullable(description));
    }

    private void validateActiveStaff(Connection con, List<Integer> ids) throws SQLException {
        String marks = String.join(",", java.util.Collections.nCopies(ids.size(), "?"));
        try (PreparedStatement ps = con.prepareStatement("SELECT COUNT(*) FROM users WHERE is_active=1 AND id IN (" + marks + ")")) {
            for (int i=0;i<ids.size();i++) ps.setInt(i+1, ids.get(i));
            try (ResultSet rs = ps.executeQuery()) { rs.next(); if (rs.getInt(1) != ids.size()) throw new IllegalArgumentException("Satu atau lebih akaun pekerja tidak aktif atau tidak sah."); }
        }
    }

    private List<Map<String,Object>> loadStaff(Connection con) throws SQLException {
        List<Map<String,Object>> rows = new ArrayList<>();
        try (PreparedStatement ps = con.prepareStatement("SELECT id,name,email,department FROM users WHERE is_active=1 ORDER BY name"); ResultSet rs = ps.executeQuery()) {
            while (rs.next()) { Map<String,Object> m = new HashMap<>(); m.put("id",rs.getInt("id")); m.put("name",rs.getString("name")); m.put("email",rs.getString("email")); m.put("department",rs.getString("department")); rows.add(m); }
        } return rows;
    }

    private List<Map<String,Object>> loadActivities(Connection con, String search, String type,
            String staffId, String dateFrom, String dateTo) throws SQLException {
        List<Map<String,Object>> rows = new ArrayList<>();
        StringBuilder sql = new StringBuilder("SELECT a.id,a.title,a.activity_type,a.activity_date,a.location,a.organizer,a.description,(SELECT COUNT(*) FROM staff_activity_attendees aa WHERE aa.activity_id=a.id) attendee_count,(SELECT COALESCE(SUM(aa.hours),0) FROM staff_activity_attendees aa WHERE aa.activity_id=a.id) total_hours FROM staff_activities a WHERE 1=1");
        List<Object> params = new ArrayList<>();
        if (!search.isBlank()) {
            sql.append(" AND (a.title LIKE ? OR a.activity_type LIKE ? OR a.location LIKE ? OR a.organizer LIKE ? OR a.description LIKE ? OR EXISTS (SELECT 1 FROM staff_activity_attendees sx JOIN users ux ON ux.id=sx.staff_id WHERE sx.activity_id=a.id AND (ux.name LIKE ? OR ux.email LIKE ? OR ux.department LIKE ?)))");
            String value = "%" + search + "%";
            for (int i=0;i<8;i++) params.add(value);
        }
        if (!type.isBlank()) { sql.append(" AND a.activity_type=?"); params.add(type); }
        if (!staffId.isBlank()) { sql.append(" AND EXISTS (SELECT 1 FROM staff_activity_attendees sf WHERE sf.activity_id=a.id AND sf.staff_id=?)"); params.add(Integer.parseInt(staffId)); }
        if (!dateFrom.isBlank()) { sql.append(" AND a.activity_date>=?"); params.add(Date.valueOf(dateFrom)); }
        if (!dateTo.isBlank()) { sql.append(" AND a.activity_date<=?"); params.add(Date.valueOf(dateTo)); }
        sql.append(" ORDER BY a.activity_date DESC,a.id DESC");
        try (PreparedStatement ps = con.prepareStatement(sql.toString())) {
            for (int i=0;i<params.size();i++) ps.setObject(i+1, params.get(i));
            try (ResultSet rs = ps.executeQuery()) {
            while (rs.next()) { Map<String,Object> m = activityMap(rs); m.put("attendeeCount",rs.getInt("attendee_count")); m.put("totalHours",rs.getBigDecimal("total_hours")); rows.add(m); }
            }
        } return rows;
    }

    private boolean isActiveStaff(Connection con, int id) throws SQLException {
        try (PreparedStatement ps = con.prepareStatement("SELECT 1 FROM users WHERE id=? AND is_active=1")) {
            ps.setInt(1,id); try (ResultSet rs=ps.executeQuery()) { return rs.next(); }
        }
    }

    private boolean validDate(String value) {
        try { LocalDate.parse(value); return value.matches("\\d{4}-\\d{2}-\\d{2}"); }
        catch (Exception ex) { return false; }
    }

    private Map<String,Object> loadActivity(Connection con, int id) throws SQLException {
        try (PreparedStatement ps = con.prepareStatement("SELECT a.id,a.title,a.activity_type,a.activity_date,a.location,a.organizer,a.description,(SELECT AVG(hours) FROM staff_activity_attendees WHERE activity_id=a.id) AS hours FROM staff_activities a WHERE a.id=?")) {
            ps.setInt(1,id); try (ResultSet rs=ps.executeQuery()) { if (!rs.next()) throw new IllegalArgumentException("Aktiviti tidak dijumpai."); Map<String,Object> activity=activityMap(rs); activity.put("hours",rs.getBigDecimal("hours")); return activity; }
        }
    }

    private List<Integer> loadAttendeeIds(Connection con, int id) throws SQLException {
        List<Integer> ids = new ArrayList<>();
        try (PreparedStatement ps = con.prepareStatement("SELECT staff_id FROM staff_activity_attendees WHERE activity_id=?")) {
            ps.setInt(1,id); try (ResultSet rs=ps.executeQuery()) { while(rs.next()) ids.add(rs.getInt(1)); }
        } return ids;
    }

    private List<Map<String,Object>> loadStaffActivities(Connection con, int userId) throws SQLException {
        List<Map<String,Object>> rows = new ArrayList<>();
        String sql = "SELECT a.id,a.title,a.activity_type,a.activity_date,a.location,a.organizer,a.description,aa.hours FROM staff_activity_attendees aa JOIN staff_activities a ON a.id=aa.activity_id WHERE aa.staff_id=? ORDER BY a.activity_date DESC,a.id DESC";
        try (PreparedStatement ps=con.prepareStatement(sql)) { ps.setInt(1,userId); try(ResultSet rs=ps.executeQuery()) { while(rs.next()) { Map<String,Object> m=activityMap(rs); m.put("hours",rs.getBigDecimal("hours")); rows.add(m); } } }
        return rows;
    }

    private Map<String,Object> activityMap(ResultSet rs) throws SQLException {
        Map<String,Object> m=new HashMap<>();
        m.put("id",rs.getInt("id")); m.put("title",rs.getString("title")); m.put("type",rs.getString("activity_type"));
        m.put("date",rs.getDate("activity_date")); m.put("location",rs.getString("location"));
        m.put("organizer",rs.getString("organizer")); m.put("description",rs.getString("description")); return m;
    }
    private String required(String v,String label) { String s=clean(v); if(s.isBlank()) throw new IllegalArgumentException(label+" wajib diisi."); return s; }
    private String clean(String v) { return v==null?"":v.trim(); }
    private String nullable(String v) { return v.isBlank()?null:v; }
    private int positiveId(String v) { try { int n=Integer.parseInt(v); if(n>0)return n; } catch(Exception ignored){} throw new IllegalArgumentException("ID aktiviti atau pekerja tidak sah."); }
}
