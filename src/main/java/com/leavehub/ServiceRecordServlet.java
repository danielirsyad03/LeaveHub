package com.leavehub;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import java.io.IOException;
import java.sql.Connection;
import java.sql.Date;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.Statement;
import java.time.LocalDate;
import java.util.*;

@WebServlet("/service-records")
public class ServiceRecordServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;
    private static final List<String> TYPES = List.of("PROMOTION", "APPOINTMENT", "TRANSFER", "TRAINING", "AWARD", "OTHER");

    @Override protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        HttpSession session = req.getSession(false);
        if (session == null || session.getAttribute("userId") == null) { resp.sendRedirect(req.getContextPath() + "/"); return; }
        int userId = userId(session);
        boolean admin = isAdmin(session);
        try (Connection con = DBConnection.getConnection()) {
            if (admin) {
                req.setAttribute("staff", loadStaff(con));
                String selected = clean(req.getParameter("staffId"));
                int staffId = selected.isBlank() ? 0 : positiveId(selected);
                if (staffId > 0 && !isEligibleStaff(con, staffId)) staffId = 0;
                req.setAttribute("selectedStaffId", staffId);
                req.setAttribute("records", loadRecords(con, staffId));
                String edit = clean(req.getParameter("edit"));
                if (!edit.isBlank()) req.setAttribute("editRecord", loadRecord(con, positiveId(edit)));
                req.getRequestDispatcher("/service-records-admin.jsp").forward(req, resp);
            } else {
                req.setAttribute("records", loadRecords(con, userId));
                req.getRequestDispatcher("/my-service-records.jsp").forward(req, resp);
            }
        } catch (IllegalArgumentException e) { resp.sendError(404); }
          catch (Exception e) { throw new ServletException("Unable to load service records.", e); }
    }

    @Override protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        HttpSession session = req.getSession(false);
        if (session == null || session.getAttribute("userId") == null) { resp.sendRedirect(req.getContextPath() + "/"); return; }
        if (!isAdmin(session)) { resp.sendError(HttpServletResponse.SC_FORBIDDEN); return; }
        req.setCharacterEncoding("UTF-8");
        String back = req.getContextPath() + "/service-records";
        String staffParam = clean(req.getParameter("staffId"));
        if (!staffParam.isBlank()) {
            try { staffParam = String.valueOf(positiveId(staffParam)); }
            catch (IllegalArgumentException ignored) { staffParam = ""; }
        }
        if (!staffParam.isBlank()) back += "?staffId=" + staffParam;
        try (Connection con = DBConnection.getConnection()) {
            String action = clean(req.getParameter("action"));
            String rawId = clean(req.getParameter("id"));
            int id = rawId.isBlank() ? 0 : positiveId(rawId);
            if ("delete".equals(action)) {
                if (id == 0) throw new IllegalArgumentException("ID rekod tidak sah.");
                try (PreparedStatement ps = con.prepareStatement("DELETE FROM staff_service_records WHERE id=?")) {
                    ps.setInt(1, id); if (ps.executeUpdate() == 0) throw new IllegalArgumentException("Rekod tidak ditemui.");
                }
                ActivityLogUtil.log(con, req, "DELETE_SERVICE_RECORD", "Rekod perkhidmatan ID " + id + " dipadam.", "SERVICE_RECORD", id);
                session.setAttribute("serviceRecordMessage", "Rekod berjaya dipadam.");
            } else if ("save".equals(action)) {
                int staffId = positiveId(req.getParameter("staffId"));
                if (!isEligibleStaff(con, staffId)) throw new IllegalArgumentException("Pilih pekerja yang sah.");
                String type = clean(req.getParameter("recordType"));
                if (!TYPES.contains(type)) throw new IllegalArgumentException("Jenis rekod tidak sah.");
                String title = required(req.getParameter("title"), "Tajuk");
                Date recordDate;
                try { recordDate = Date.valueOf(LocalDate.parse(required(req.getParameter("recordDate"), "Tarikh"))); }
                catch (Exception e) { throw new IllegalArgumentException("Tarikh tidak sah."); }
                String position = clean(req.getParameter("position"));
                String reference = clean(req.getParameter("referenceNo"));
                String remarks = clean(req.getParameter("remarks"));
                if (id == 0) {
                    String sql = "INSERT INTO staff_service_records (staff_id,record_type,title,record_date,position,reference_no,remarks,created_by) VALUES (?,?,?,?,?,?,?,?)";
                    try (PreparedStatement ps = con.prepareStatement(sql, Statement.RETURN_GENERATED_KEYS)) {
                        bind(ps, staffId, type, title, recordDate, position, reference, remarks);
                        ps.setInt(8, userId(session)); ps.executeUpdate();
                        try (ResultSet keys = ps.getGeneratedKeys()) { if (keys.next()) id = keys.getInt(1); }
                    }
                } else {
                    try (PreparedStatement ps = con.prepareStatement("UPDATE staff_service_records SET staff_id=?,record_type=?,title=?,record_date=?,position=?,reference_no=?,remarks=? WHERE id=?")) {
                        bind(ps, staffId, type, title, recordDate, position, reference, remarks); ps.setInt(8, id);
                        if (ps.executeUpdate() == 0) throw new IllegalArgumentException("Rekod tidak ditemui.");
                    }
                }
                ActivityLogUtil.log(con, req, "SAVE_SERVICE_RECORD", "Rekod perkhidmatan ‘" + title + "’ disimpan.", "SERVICE_RECORD", id);
                session.setAttribute("serviceRecordMessage", "Rekod perkhidmatan berjaya disimpan.");
                back = req.getContextPath() + "/service-records?staffId=" + staffId;
            } else throw new IllegalArgumentException("Tindakan tidak sah.");
        } catch (IllegalArgumentException e) {
            session.setAttribute("serviceRecordError", e.getMessage());
        } catch (Exception e) { throw new ServletException("Unable to save service record.", e); }
        resp.sendRedirect(back);
    }

    private void bind(PreparedStatement ps, int staffId, String type, String title, Date date, String position, String ref, String remarks) throws Exception {
        ps.setInt(1, staffId); ps.setString(2, type); ps.setString(3, title); ps.setDate(4, date);
        ps.setString(5, emptyToNull(position)); ps.setString(6, emptyToNull(ref)); ps.setString(7, emptyToNull(remarks));
    }
    private List<Map<String,Object>> loadStaff(Connection c) throws Exception {
        List<Map<String,Object>> rows=new ArrayList<>();
        try (PreparedStatement p=c.prepareStatement("SELECT id,name,role,position,department FROM users WHERE is_active=1 AND role IN ('STAFF','HOD','MANAGEMENT') ORDER BY name"); ResultSet r=p.executeQuery()) {
            while(r.next()){Map<String,Object> m=new HashMap<>();m.put("id",r.getInt("id"));m.put("name",r.getString("name"));m.put("role",r.getString("role"));m.put("position",r.getString("position"));m.put("department",r.getString("department"));rows.add(m);}
        } return rows;
    }
    private List<Map<String,Object>> loadRecords(Connection c,int staffId) throws Exception {
        List<Map<String,Object>> rows=new ArrayList<>(); String sql="SELECT r.*,u.name AS staff_name,u.position AS staff_position,u.department FROM staff_service_records r JOIN users u ON u.id=r.staff_id WHERE (?=0 OR r.staff_id=?) ORDER BY r.record_date DESC,r.id DESC";
        try(PreparedStatement p=c.prepareStatement(sql)){p.setInt(1,staffId);p.setInt(2,staffId);try(ResultSet r=p.executeQuery()){while(r.next()){Map<String,Object>m=new HashMap<>();for(String k:List.of("id","staff_id","record_type","title","record_date","position","reference_no","remarks","staff_name","staff_position","department"))m.put(k,r.getObject(k));rows.add(m);}}}return rows;
    }
    private Map<String,Object> loadRecord(Connection c,int id) throws Exception { try(PreparedStatement p=c.prepareStatement("SELECT * FROM staff_service_records WHERE id=?")){p.setInt(1,id);try(ResultSet r=p.executeQuery()){if(!r.next())throw new IllegalArgumentException();Map<String,Object>m=new HashMap<>();for(String k:List.of("id","staff_id","record_type","title","record_date","position","reference_no","remarks"))m.put(k,r.getObject(k));return m;}} }
    private boolean isEligibleStaff(Connection c,int id)throws Exception{try(PreparedStatement p=c.prepareStatement("SELECT 1 FROM users WHERE id=? AND is_active=1 AND role IN ('STAFF','HOD','MANAGEMENT')")){p.setInt(1,id);try(ResultSet r=p.executeQuery()){return r.next();}}}
    private static boolean isAdmin(HttpSession s){return "HR".equalsIgnoreCase(String.valueOf(s.getAttribute("userRole")));}
    private static int userId(HttpSession s){return positiveId(String.valueOf(s.getAttribute("userId")));}
    private static int positiveId(String x){try{int n=Integer.parseInt(x);if(n>0)return n;}catch(Exception ignored){}throw new IllegalArgumentException("ID tidak sah.");}
    private static String clean(String x){return x==null?"":x.trim();}
    private static String required(String x,String label){String s=clean(x);if(s.isBlank())throw new IllegalArgumentException(label+" wajib diisi.");return s;}
    private static String emptyToNull(String x){return x.isBlank()?null:x;}
}
