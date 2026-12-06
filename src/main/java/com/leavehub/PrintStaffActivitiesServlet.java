package com.leavehub;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;

import java.io.IOException;
import java.io.PrintWriter;
import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;
import java.sql.Connection;
import java.sql.Date;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.List;

@WebServlet("/print-staff-activities")
public class PrintStaffActivitiesServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;
    private static final List<String> TYPES = List.of("Workshop", "Training", "Seminar", "Conference", "Course", "Other");

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        HttpSession session = req.getSession(false);
        if (session == null || session.getAttribute("userId") == null) {
            resp.sendRedirect(req.getContextPath() + "/");
            return;
        }
        if (!"HR".equalsIgnoreCase(String.valueOf(session.getAttribute("userRole")))) {
            resp.sendError(HttpServletResponse.SC_FORBIDDEN, "Akses mencetak rekod aktiviti hanya dibenarkan kepada HR.");
            return;
        }

        String search = clean(req.getParameter("q"));
        String type = clean(req.getParameter("filterType"));
        String staffText = clean(req.getParameter("filterStaff"));
        String dateFrom = validDate(clean(req.getParameter("dateFrom"))) ? clean(req.getParameter("dateFrom")) : "";
        String dateTo = validDate(clean(req.getParameter("dateTo"))) ? clean(req.getParameter("dateTo")) : "";
        if (!TYPES.contains(type)) type = "";
        Integer staffId = null;
        if (!staffText.isBlank()) {
            try { int parsed = Integer.parseInt(staffText); if (parsed > 0) staffId = parsed; }
            catch (NumberFormatException ignored) { }
        }

        StringBuilder sql = new StringBuilder("SELECT a.title,a.activity_type,a.activity_date,a.location,a.organizer,a.description,u.name AS staff_name,u.department,aa.hours FROM staff_activities a JOIN staff_activity_attendees aa ON aa.activity_id=a.id JOIN users u ON u.id=aa.staff_id WHERE 1=1");
        List<Object> params = new ArrayList<>();
        if (!search.isBlank()) {
            sql.append(" AND (a.title LIKE ? OR a.activity_type LIKE ? OR a.location LIKE ? OR a.organizer LIKE ? OR a.description LIKE ? OR u.name LIKE ? OR u.email LIKE ? OR u.department LIKE ?)");
            String value = "%" + search + "%";
            for (int i = 0; i < 8; i++) params.add(value);
        }
        if (!type.isBlank()) { sql.append(" AND a.activity_type=?"); params.add(type); }
        if (staffId != null) { sql.append(" AND aa.staff_id=?"); params.add(staffId); }
        if (!dateFrom.isBlank()) { sql.append(" AND a.activity_date>=?"); params.add(Date.valueOf(dateFrom)); }
        if (!dateTo.isBlank()) { sql.append(" AND a.activity_date<=?"); params.add(Date.valueOf(dateTo)); }
        sql.append(" ORDER BY a.activity_date DESC,a.title ASC,u.name ASC");

        resp.setContentType("text/html; charset=UTF-8");
        resp.setCharacterEncoding("UTF-8");
        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql.toString());
             PrintWriter out = resp.getWriter()) {
            for (int i = 0; i < params.size(); i++) ps.setObject(i + 1, params.get(i));
            String staffName = "";
            if (staffId != null) {
                try (PreparedStatement staffQuery = con.prepareStatement("SELECT name FROM users WHERE id=?")) {
                    staffQuery.setInt(1, staffId);
                    try (ResultSet staffResult = staffQuery.executeQuery()) {
                        if (staffResult.next()) staffName = staffResult.getString(1);
                    }
                }
            }
            int printedCount;
            try (ResultSet rs = ps.executeQuery()) {
                printedCount = render(req, out, rs, search, type, staffId, staffName, dateFrom, dateTo);
            }
            try {
                ActivityLogUtil.log(con, req, "PRINT_STAFF_ACTIVITIES",
                        "Mencetak senarai aktiviti staf (" + printedCount + " rekod peserta).",
                        "STAFF_ACTIVITY", null);
            } catch (SQLException ignored) { }
        } catch (SQLException ex) {
            throw new ServletException("Tidak dapat menyediakan senarai aktiviti untuk dicetak.", ex);
        }
    }

    private int render(HttpServletRequest req, PrintWriter out, ResultSet rs, String search,
            String type, Integer staffId, String staffName, String dateFrom, String dateTo) throws SQLException {
        String name = req.getSession(false).getAttribute("userName") == null
                ? "Pentadbir" : String.valueOf(req.getSession(false).getAttribute("userName"));
        int count = 0;
        double totalHours = 0;
        StringBuilder rows = new StringBuilder();
        while (rs.next()) {
            count++;
            double hours = rs.getBigDecimal("hours").doubleValue();
            totalHours += hours;
            rows.append("<tr><td class=\"date-cell\">").append(date(rs.getDate("activity_date")))
                .append("</td><td class=\"activity-cell\"><strong>").append(esc(rs.getString("title"))).append("</strong>");
            String description = rs.getString("description");
            if (description != null && !description.isBlank()) rows.append("<small>").append(esc(description)).append("</small>");
            rows.append("</td><td>").append(typeLabel(rs.getString("activity_type")))
                .append("</td><td class=\"user-cell\">").append(esc(rs.getString("staff_name")))
                .append("</td><td>").append(esc(emptyDash(rs.getString("department"))))
                .append("</td><td>").append(esc(emptyDash(rs.getString("location"))))
                .append("</td><td>").append(esc(emptyDash(rs.getString("organizer"))))
                .append("</td><td class=\"hours-cell\">").append(String.format(java.util.Locale.ROOT, "%.2f", hours)).append(" jam</td></tr>");
        }

        StringBuilder filterText = new StringBuilder();
        if (!search.isBlank()) addFilter(filterText, "Carian", search);
        if (!type.isBlank()) addFilter(filterText, "Jenis Aktiviti", typeLabel(type));
        if (staffId != null) addFilter(filterText, "Nama Staf", staffName.isBlank() ? "Dipilih" : staffName);
        if (!dateFrom.isBlank()) addFilter(filterText, "Tarikh Mula", date(dateFrom));
        if (!dateTo.isBlank()) addFilter(filterText, "Tarikh Akhir", date(dateTo));

        String printDate = LocalDateTime.now().format(DateTimeFormatter.ofPattern("dd/MM/yyyy HH:mm"));
        String contextPath = req.getContextPath();
        String backUrl = contextPath + "/staff-activities" + queryString(search, type, staffId, dateFrom, dateTo);
        out.println("""
                <!DOCTYPE html>
                <html lang="ms">
                <head>
                    <meta charset="UTF-8">
                    <meta name="viewport" content="width=device-width, initial-scale=1.0">
                    <title>Cetak Senarai Aktiviti Staf</title>
                    <style>
                        * { box-sizing: border-box; }
                        html, body { width:100%; max-width:100%; overflow-x:hidden; }
                        body { margin:0; padding:24px; background:#f4f5f7; color:#263143; font-family:"Segoe UI",Arial,sans-serif; font-size:14px; }
                        .top-actions-wrapper { width:100%; max-width:1500px; margin:0 auto 14px; }
                        .actions { width:100%; display:flex; align-items:center; justify-content:flex-end; gap:10px; padding:12px 14px; background:#fff; border:1px solid #e2e5e9; border-radius:12px; box-shadow:0 4px 15px rgba(0,0,0,.045); }
                        .actions-info { margin-right:auto; }
                        .actions-info strong { display:block; color:#172033; font-size:14px; font-weight:700; }
                        .actions-info span { display:block; margin-top:3px; color:#7d8796; font-size:11px; }
                        .btn { min-height:40px; display:inline-flex; align-items:center; justify-content:center; padding:0 18px; border-radius:8px; font-family:inherit; font-size:12px; font-weight:700; line-height:1; text-decoration:none; cursor:pointer; transition:background .15s ease,border-color .15s ease,color .15s ease,transform .15s ease,box-shadow .15s ease; }
                        .btn:hover { transform:translateY(-1px); }
                        .btn-print { border:1px solid #8d1f2d; background:#8d1f2d; color:#fff; box-shadow:0 3px 8px rgba(141,31,45,.13); }
                        .btn-print:hover { background:#761824; border-color:#761824; box-shadow:0 4px 10px rgba(141,31,45,.18); }
                        .btn-back { border:1px solid #d8dde4; background:#fff; color:#515c6d; }
                        .btn-back:hover { background:#f7f8fa; border-color:#c9ced6; color:#303a49; }
                        .page { width:100%; max-width:1500px; margin:auto; padding:30px; background:#fff; border:1px solid #e2e5e9; border-radius:14px; box-shadow:0 5px 20px rgba(0,0,0,.06); }
                        .header { display:flex; align-items:center; gap:22px; padding-bottom:20px; border-bottom:3px solid #8d1f2d; }
                        .logo { width:150px; height:auto; flex-shrink:0; }
                        .company { flex:1; }
                        .company h1 { margin:0; color:#8d1f2d; font-size:25px; font-weight:700; }
                        .company p { margin:5px 0 0; color:#737e90; font-size:13px; }
                        .title { margin:24px 0 20px; text-align:center; }
                        .title h2 { margin:0; color:#172033; font-size:22px; font-weight:700; }
                        .title p { margin:6px 0 0; color:#7d8796; font-size:12px; }
                        .meta { display:grid; grid-template-columns:repeat(3,1fr); gap:12px; margin-bottom:16px; }
                        .meta-box { min-height:60px; padding:11px 13px; background:#fafafa; border:1px solid #e4e6ea; border-radius:8px; }
                        .meta-label { display:block; margin-bottom:5px; color:#8a93a2; font-size:10px; font-weight:700; text-transform:uppercase; letter-spacing:.2px; }
                        .meta-value { color:#30394a; font-size:12px; font-weight:600; }
                        .filter-info { margin-bottom:16px; padding:11px 13px; background:#fff8f8; border:1px solid #f0dfe2; border-radius:8px; color:#596273; font-size:11px; line-height:1.6; }
                        .filter-info strong { color:#8d1f2d; font-weight:700; }
                        .table-wrapper { width:100%; overflow:hidden; border-radius:5px; }
                        table { width:100%; border-collapse:collapse; table-layout:fixed; }
                        th { padding:10px 8px; background:#8d1f2d; border:1px solid #761925; color:#fff; font-size:10px; font-weight:700; line-height:1.35; text-align:left; vertical-align:middle; }
                        td { padding:9px 8px; border:1px solid #dfe2e7; color:#424c5d; font-size:10.5px; line-height:1.5; vertical-align:top; overflow-wrap:anywhere; }
                        tbody tr:nth-child(even) { background:#fafafa; }
                        tbody tr:hover { background:#fffafa; }
                        .date-cell { color:#505a6a; }
                        .activity-cell strong,.user-cell { color:#253044; font-weight:600; }
                        td small { display:block; margin-top:4px; color:#8c96a6; font-size:9.5px; line-height:1.4; white-space:pre-wrap; }
                        .hours-cell { white-space:nowrap; font-weight:700; }
                        .empty { padding:28px!important; color:#7d8796; font-size:12px!important; text-align:center; }
                        .summary { margin-top:16px; padding-top:13px; border-top:1px solid #ddd; color:#4b5668; font-size:11px; }
                        .summary strong { color:#172033; font-weight:700; }
                        .footer { margin-top:24px; padding-top:13px; border-top:1px solid #ddd; color:#8a929f; font-size:10px; text-align:center; }
                        @media(max-width:1000px) { body{padding:15px}.page{padding:20px}th{font-size:9.5px;padding:9px 6px}td{font-size:10px;padding:8px 6px} }
                        @media(max-width:700px) { .actions{flex-wrap:wrap}.actions-info{width:100%;margin-right:0;margin-bottom:4px}.btn{flex:1}.meta{grid-template-columns:1fr}.header{gap:14px}.logo{width:110px}.company h1{font-size:20px} }
                        @page { size:A4 landscape; margin:8mm; }
                        @media print { html,body{width:100%;overflow:visible}body{padding:0;background:#fff;font-size:10pt}.top-actions-wrapper{display:none!important}.page{width:100%;max-width:none;margin:0;padding:0;border:0;border-radius:0;box-shadow:none}th{font-size:8.5pt;padding:7px 6px}td{font-size:8pt;padding:7px 6px;line-height:1.35}td small{font-size:7.5pt}.meta-label{font-size:8pt}.meta-value{font-size:9pt}.summary{font-size:9pt}.footer{font-size:8pt}thead{display:table-header-group}tr{page-break-inside:avoid} }
                    </style>
                </head>
                <body>
                <div class="top-actions-wrapper"><div class="actions">
                    <div class="actions-info"><strong>Aktiviti Staf</strong><span>Cetak rekod aktiviti mengikut penapis pilihan atau kembali ke halaman pengurusan</span></div>
                    <button type="button" class="btn btn-print" onclick="window.print()">Cetak Senarai Aktiviti</button>
                    <a class="btn btn-back" href=\"""");
        out.print(esc(backUrl));
        out.println("\">Kembali</a></div></div><main class=\"page\">");
        out.print("<div class=\"header\"><img class=\"logo\" src=\"");
        out.print(esc(contextPath));
        out.println("/images/logo-pkb.png\" alt=\"PKB\"><div class=\"company\"><h1>Permodalan Kedah Berhad</h1><p>PKB Staff Management System</p></div></div>");
        out.println("<div class=\"title\"><h2>Senarai Aktiviti Staf</h2><p>Rekod penyertaan aktiviti staf mengikut penapis yang dipilih</p></div>");
        out.println("<div class=\"meta\">" + metaBox("Dicetak Oleh", name) + metaBox("Peranan", "HR") + metaBox("Tarikh Cetakan", printDate) + "</div>");
        if (filterText.length() > 0) out.println("<div class=\"filter-info\"><strong>Penapis Cetakan:</strong> " + esc(filterText.toString()) + "</div>");
        out.println("<div class=\"table-wrapper\"><table><thead><tr><th style=\"width:9%\">Tarikh</th><th style=\"width:20%\">Aktiviti / Butiran</th><th style=\"width:9%\">Jenis</th><th style=\"width:17%\">Nama Staf</th><th style=\"width:15%\">Jabatan</th><th style=\"width:12%\">Tempat</th><th style=\"width:10%\">Penganjur</th><th style=\"width:8%\">Jam Kredit</th></tr></thead><tbody>");
        out.print(count == 0 ? "<tr><td colspan=\"8\" class=\"empty\">Tiada rekod aktiviti yang sepadan dengan penapis.</td></tr>" : rows.toString());
        out.println("</tbody></table></div><div class=\"summary\"><strong>Jumlah Rekod Peserta:</strong> " + count + " rekod &nbsp;&nbsp; | &nbsp;&nbsp; <strong>Jumlah Jam Kredit:</strong> " + String.format(java.util.Locale.ROOT, "%.2f", totalHours) + " jam</div><div class=\"footer\">Dokumen ini dijana oleh PKB Staff Management System.</div></main></body></html>");
        return count;
    }

    private String metaBox(String label, String value) {
        return "<div class=\"meta-box\"><span class=\"meta-label\">" + esc(label)
                + "</span><span class=\"meta-value\">" + esc(value) + "</span></div>";
    }
    private String queryString(String search, String type, Integer staffId, String from, String to) {
        List<String> params = new ArrayList<>();
        if (!search.isBlank()) params.add("q=" + enc(search));
        if (!type.isBlank()) params.add("filterType=" + enc(type));
        if (staffId != null) params.add("filterStaff=" + staffId);
        if (!from.isBlank()) params.add("dateFrom=" + enc(from));
        if (!to.isBlank()) params.add("dateTo=" + enc(to));
        return params.isEmpty() ? "" : "?" + String.join("&", params);
    }
    private String enc(String value) { return URLEncoder.encode(value, StandardCharsets.UTF_8); }
    private void addFilter(StringBuilder b, String label, String value) {
        if (b.length() > 0) b.append(" | ");
        b.append(label).append(": ").append(value);
    }
    private boolean validDate(String value) {
        try { LocalDate.parse(value); return value.matches("\\d{4}-\\d{2}-\\d{2}"); }
        catch (Exception ex) { return false; }
    }
    private String date(java.util.Date value) {
        return value == null ? "—" : new java.text.SimpleDateFormat("dd/MM/yyyy").format(value);
    }
    private String date(String value) {
        try { return LocalDate.parse(value).format(DateTimeFormatter.ofPattern("dd/MM/yyyy")); }
        catch (Exception ex) { return value; }
    }
    private String typeLabel(String value) {
        if (value == null) return "Lain-lain";
        switch (value.toUpperCase(java.util.Locale.ROOT)) {
            case "WORKSHOP": case "BENGKEL": return "Bengkel";
            case "TRAINING": case "LATIHAN": return "Latihan";
            case "SEMINAR": return "Seminar";
            case "CONFERENCE": case "PERSIDANGAN": return "Persidangan";
            case "COURSE": case "KURSUS": return "Kursus";
            default: return "Lain-lain";
        }
    }
    private String emptyDash(String value) { return value == null || value.isBlank() ? "—" : value; }
    private String clean(String value) { return value == null ? "" : value.trim(); }
    private String esc(String value) {
        return value == null ? "" : value.replace("&", "&amp;").replace("<", "&lt;")
                .replace(">", "&gt;").replace("\"", "&quot;").replace("'", "&#39;");
    }
}
