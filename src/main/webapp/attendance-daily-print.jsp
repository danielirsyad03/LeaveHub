<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="java.time.LocalDate" %>
<%@ page import="java.time.LocalDateTime" %>
<%@ page import="java.time.LocalTime" %>
<%@ page import="java.time.format.DateTimeFormatter" %>
<%@ page import="java.sql.Timestamp" %>
<%@ page import="java.util.List" %>
<%@ page import="java.util.Map" %>
<%!
    private String dailyEscape(Object value) {
        if (value == null) return "—";
        return String.valueOf(value).replace("&", "&amp;").replace("<", "&lt;")
                .replace(">", "&gt;").replace("\"", "&quot;").replace("'", "&#39;");
    }

    private LocalDateTime dailyDateTime(Object value) {
        return value instanceof Timestamp ? ((Timestamp) value).toLocalDateTime() : null;
    }

    private String dailyTime(Object value) {
        LocalDateTime dateTime = dailyDateTime(value);
        return dateTime == null ? "—" : dateTime.format(DateTimeFormatter.ofPattern("HH:mm"));
    }

    private String dailyStatus(Map<?, ?> row, LocalDate date) {
        LocalDateTime checkIn = dailyDateTime(row.get("checkIn"));
        LocalDateTime checkOut = dailyDateTime(row.get("checkOut"));
        if (checkIn == null) {
            if (row.get("approvedLeaveType") != null) return "Cuti Diluluskan";
            if (date.getDayOfWeek() == java.time.DayOfWeek.FRIDAY || date.getDayOfWeek() == java.time.DayOfWeek.SATURDAY) return "Hari Tidak Bekerja";
            return date.isBefore(LocalDate.now()) ? "Tidak Hadir" : "Belum Hadir";
        }
        if (checkIn.toLocalTime().isAfter(LocalTime.of(8, 0))) return "Lewat";
        return checkOut == null ? "Sudah Check In" : "Lengkap - Tepat Masa";
    }
%>
<%
    LocalDate reportDate = (LocalDate) request.getAttribute("selectedDate");
    List<?> records = (List<?>) request.getAttribute("records");
    Map<?, ?> summary = (Map<?, ?>) request.getAttribute("summary");
    String userName = session.getAttribute("userName") == null ? "Pentadbir Sistem" : String.valueOf(session.getAttribute("userName"));
    String reportDateDisplay = reportDate.format(DateTimeFormatter.ofPattern("dd/MM/yyyy"));
    String printedAt = java.time.LocalDateTime.now().format(DateTimeFormatter.ofPattern("dd/MM/yyyy HH:mm"));
    String contextPath = request.getContextPath();
%>
<!DOCTYPE html>
<html lang="ms">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Cetak Rekod Kehadiran Harian</title>
    <style>
        * { box-sizing:border-box; }
        body { margin:0; padding:24px; color:#263143; background:#f4f5f7; font:13px "Segoe UI",Arial,sans-serif; }
        .top-actions { display:flex; align-items:center; justify-content:flex-end; gap:10px; max-width:1450px; margin:0 auto 16px; padding:14px 18px; border:1px solid #e1e4e8; border-radius:14px; background:#fff; }
        .actions-info { flex:1; display:flex; flex-direction:column; gap:4px; }
        .actions-info strong { color:#172033; font-size:16px; }
        .actions-info span { color:#8791a1; font-size:12px; }
        .btn { display:inline-flex; align-items:center; justify-content:center; min-height:40px; padding:0 18px; border:1px solid #d7dce4; border-radius:9px; background:#fff; color:#354155; font-weight:650; text-decoration:none; cursor:pointer; }
        .btn-print { border-color:#8d1f2d; background:#8d1f2d; color:#fff; }
        .page { max-width:1450px; margin:auto; padding:34px 38px; border:1px solid #e1e4e8; border-radius:16px; background:#fff; }
        .header { display:flex; align-items:center; gap:24px; padding-bottom:24px; border-bottom:3px solid #8d1f2d; }
        .logo { width:170px; height:auto; object-fit:contain; }
        .company h1 { margin:0; color:#8d1f2d; font-size:27px; }
        .company p { margin:5px 0 0; color:#718096; }
        .title { margin:28px 0 20px; text-align:center; }
        .title h2 { margin:0 0 5px; color:#172033; font-size:23px; }
        .title p { margin:0; color:#7b8799; }
        .meta { display:grid; grid-template-columns:repeat(3,1fr); gap:12px; margin-bottom:18px; }
        .meta-box { min-height:65px; padding:12px 14px; border:1px solid #e1e5eb; border-radius:9px; background:#fafafa; }
        .meta-label { display:block; margin-bottom:7px; color:#788499; font-size:10px; font-weight:700; text-transform:uppercase; }
        .summary { margin:0 0 14px; padding:11px 14px; border:1px solid #e7e9ed; border-radius:8px; color:#4b5669; background:#fafbfc; }
        table { width:100%; border-collapse:collapse; }
        th { padding:10px 9px; color:#fff; background:#8d1f2d; text-align:left; }
        td { padding:9px; border:1px solid #dce1e8; vertical-align:top; }
        tbody tr:nth-child(even) { background:#f8f9fb; }
        .footer { margin-top:18px; padding-top:10px; border-top:1px solid #e1e5eb; color:#8791a1; font-size:10px; text-align:center; }
        @page { size:landscape; margin:12mm; }
        @media print { body { padding:0; background:#fff; } .top-actions { display:none; } .page { max-width:none; padding:0; border:0; border-radius:0; } }
        @media (max-width:700px) { body { padding:10px; } .top-actions { flex-wrap:wrap; } .page { padding:18px; overflow:auto; } .meta { grid-template-columns:1fr; } table { min-width:850px; } }
    </style>
</head>
<body>
    <div class="top-actions">
        <div class="actions-info"><strong>Rekod Kehadiran Harian</strong><span>Cetak senarai kehadiran atau kembali ke Rekod Kehadiran</span></div>
        <button class="btn btn-print" type="button" onclick="window.print()">Cetak Rekod Kehadiran</button>
        <a class="btn" href="<%= contextPath %>/attendance-records?date=<%= reportDate %>">Kembali</a>
    </div>
    <main class="page">
        <div class="header">
            <img class="logo" src="<%= contextPath %>/images/logo-pkb.png" alt="PKB">
            <div class="company"><h1>Permodalan Kedah Berhad</h1><p>PKB Staff Management System</p></div>
        </div>
        <div class="title"><h2>Rekod Kehadiran Harian</h2><p>Senarai kehadiran staf PKB mengikut tarikh</p></div>
        <div class="meta">
            <div class="meta-box"><span class="meta-label">Dicetak Oleh</span><%= dailyEscape(userName) %></div>
            <div class="meta-box"><span class="meta-label">Tarikh Rekod</span><%= reportDateDisplay %></div>
            <div class="meta-box"><span class="meta-label">Tarikh Cetakan</span><%= printedAt %></div>
        </div>
        <div class="summary"><strong>Jumlah Staf:</strong> <%= summary.get("total") %> &nbsp; | &nbsp; <strong>Sudah Check In:</strong> <%= summary.get("hadir") %> &nbsp; | &nbsp; <strong>Lengkap:</strong> <%= summary.get("selesai") %> &nbsp; | &nbsp; <strong>Belum hadir / status lain:</strong> <%= summary.get("belumHadir") %></div>
        <table>
            <thead><tr><th>Bil.</th><th>Nama</th><th>Jawatan</th><th>Jabatan</th><th>Check In</th><th>Check Out</th><th>Jarak Masuk</th><th>Jarak Keluar</th><th>Status</th></tr></thead>
            <tbody>
            <% int index=0; for (Object item : records) { Map<?,?> row=(Map<?,?>)item; index++; %>
                <tr>
                    <td><%= index %></td>
                    <td><%= dailyEscape(row.get("name")) %></td>
                    <td><%= dailyEscape(row.get("position")) %></td>
                    <td><%= dailyEscape(row.get("department")) %></td>
                    <td><%= dailyTime(row.get("checkIn")) %></td>
                    <td><%= dailyTime(row.get("checkOut")) %></td>
                    <td><%= dailyEscape(row.get("checkInDistance")) %><%= row.get("checkInDistance") == null ? "" : " m" %></td>
                    <td><%= dailyEscape(row.get("checkOutDistance")) %><%= row.get("checkOutDistance") == null ? "" : " m" %></td>
                    <td><%= dailyStatus(row, reportDate) %></td>
                </tr>
            <% } if (records.isEmpty()) { %><tr><td colspan="9" style="text-align:center">Tiada rekod kehadiran untuk tarikh ini.</td></tr><% } %>
            </tbody>
        </table>
        <div class="footer">Dokumen ini dijana oleh PKB Staff Management System.</div>
    </main>
</body>
</html>
