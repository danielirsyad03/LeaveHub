<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="java.time.YearMonth" %>
<%@ page import="java.time.format.DateTimeFormatter" %>
<%@ page import="java.util.List" %>
<%@ page import="java.util.Map" %>
<%@ page import="java.sql.Timestamp" %>
<%@ page import="java.time.LocalDateTime" %>
<%!
    private String reportEscape(Object value) {
        if (value == null) return "—";
        return String.valueOf(value).replace("&", "&amp;").replace("<", "&lt;")
                .replace(">", "&gt;").replace("\"", "&quot;").replace("'", "&#39;");
    }

    private LocalDateTime reportDateTime(Object value) {
        if (value instanceof Timestamp) return ((Timestamp) value).toLocalDateTime();
        return null;
    }

    private String reportTime(Object value) {
        LocalDateTime dateTime = reportDateTime(value);
        return dateTime == null ? "—" : dateTime.format(DateTimeFormatter.ofPattern("HH:mm"));
    }
%>
<%
    Map<?, ?> staff = (Map<?, ?>) request.getAttribute("reportStaff");
    YearMonth month = (YearMonth) request.getAttribute("reportMonth");
    List<?> records = (List<?>) request.getAttribute("monthlyRecords");
    DateTimeFormatter dateFormat = DateTimeFormatter.ofPattern("dd/MM/yyyy");
    String contextPath = request.getContextPath();
    String returnUrl = contextPath + "/attendance-records?staffId="
            + java.net.URLEncoder.encode(String.valueOf(staff.get("id")), java.nio.charset.StandardCharsets.UTF_8)
            + "&month=" + java.net.URLEncoder.encode(String.valueOf(month), java.nio.charset.StandardCharsets.UTF_8);
    String userName = session.getAttribute("userName") == null ? "Pentadbir Sistem" : String.valueOf(session.getAttribute("userName"));
    String printedAt = java.time.LocalDateTime.now().format(DateTimeFormatter.ofPattern("dd/MM/yyyy HH:mm"));
%>
<!DOCTYPE html>
<html lang="ms">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Rekod Kehadiran Bulanan - <%= reportEscape(staff.get("name")) %></title>
    <style>
        * { box-sizing:border-box; }
        body { margin:0; padding:24px; color:#263143; font:13px "Segoe UI",Arial,sans-serif; background:#f4f5f7; }
        .sheet { max-width:1450px; margin:auto; padding:34px 38px; background:#fff; border:1px solid #e1e4e8; border-radius:16px; }
        .top-actions { display:flex; align-items:center; justify-content:flex-end; gap:10px; max-width:1450px; margin:0 auto 16px; padding:14px 18px; border:1px solid #e1e4e8; border-radius:14px; background:#fff; }
        .actions-info { flex:1; display:flex; flex-direction:column; gap:4px; }
        .actions-info strong { color:#172033; font-size:16px; }
        .actions-info span { color:#8791a1; font-size:12px; }
        .btn { display:inline-flex; align-items:center; justify-content:center; min-height:40px; padding:0 18px; border:1px solid #d7dce4; border-radius:9px; background:#fff; color:#354155; font-weight:650; text-decoration:none; cursor:pointer; }
        .btn-print { border-color:#8d1f2d; background:#8d1f2d; color:#fff; }
        .company-header { display:flex; align-items:center; gap:24px; padding-bottom:24px; border-bottom:3px solid #8d1f2d; }
        .logo { width:170px; height:auto; object-fit:contain; }
        .company h1 { margin:0; color:#8d1f2d; font-size:27px; }
        .company p { margin:5px 0 0; color:#718096; }
        .title { margin:28px 0 20px; text-align:center; }
        .title h2 { margin:0 0 5px; color:#172033; font-size:23px; }
        .title p { margin:0; color:#7b8799; }
        .sub { margin:0 0 22px; color:#647087; }
        .meta { display:grid; grid-template-columns:repeat(3,1fr); gap:10px; margin-bottom:18px; }
        .meta div, .metric { padding:12px; border:1px solid #e1e5eb; border-radius:8px; }
        .label { display:block; margin-bottom:5px; color:#748096; font-size:10px; font-weight:bold; text-transform:uppercase; }
        .metrics { display:grid; grid-template-columns:repeat(4,1fr); gap:10px; margin:18px 0; }
        .metric strong { display:block; margin-top:5px; font-size:20px; }
        table { width:100%; border-collapse:collapse; }
        th { background:#811b2b; color:#fff; text-align:left; }
        th, td { padding:9px 8px; border:1px solid #dce1e8; }
        tbody tr:nth-child(even) { background:#f7f8fa; }
        .note { margin-top:14px; color:#68758a; font-size:11px; }
        .footer { margin-top:18px; padding-top:10px; border-top:1px solid #e1e5eb; color:#8791a1; font-size:10px; text-align:center; }
        @page { size:landscape; margin:12mm; }
        @media print { body { padding:0; background:#fff; } .sheet { max-width:none; border:0; border-radius:0; padding:0; } .top-actions { display:none; } }
        @media (max-width:700px) { body { padding:10px; } .sheet { padding:18px; overflow:auto; } .meta,.metrics { grid-template-columns:repeat(2,1fr); } table { min-width:700px; } }
    </style>
</head>
<body>
    <div class="top-actions">
        <div class="actions-info"><strong>Rekod Kehadiran Bulanan</strong><span>Cetak laporan kehadiran atau kembali ke Rekod Kehadiran</span></div>
        <button class="btn btn-print" type="button" onclick="window.print()">Cetak Rekod Kehadiran</button>
        <a class="btn" href="<%= returnUrl %>">Kembali</a>
    </div>
    <main class="sheet">
        <div class="company-header">
            <img class="logo" src="<%= contextPath %>/images/logo-pkb.png" alt="PKB">
            <div class="company"><h1>Permodalan Kedah Berhad</h1><p>PKB Staff Management System</p></div>
        </div>
        <div class="title"><h2>Rekod Kehadiran Bulanan</h2><p>Semakan masa masuk dan ketepatan masa staf</p></div>
        <div class="meta">
            <div><span class="label">Dicetak Oleh</span><%= reportEscape(userName) %></div>
            <div><span class="label">Peranan</span>Pentadbir Sistem</div>
            <div><span class="label">Tarikh Cetakan</span><%= printedAt %></div>
        </div>
        <div class="meta">
            <div><span class="label">Nama</span><%= reportEscape(staff.get("name")) %></div>
            <div><span class="label">Jawatan</span><%= reportEscape(staff.get("position")) %></div>
            <div><span class="label">Bulan Laporan</span><%= month.format(DateTimeFormatter.ofPattern("MMMM yyyy", java.util.Locale.forLanguageTag("ms-MY"))) %></div>
        </div>
        <div class="metrics">
            <div class="metric"><span class="label">Hari direkodkan</span><strong><%= records.size() %></strong></div>
            <div class="metric"><span class="label">Check in tepat masa (≤ 8:00)</span><strong><%= request.getAttribute("punctualCount") %></strong></div>
            <div class="metric"><span class="label">Check in lewat (&gt; 8:00)</span><strong><%= request.getAttribute("lateCount") %></strong></div>
            <div class="metric"><span class="label">Belum check out</span><strong><%= request.getAttribute("incompleteCount") %></strong></div>
        </div>
        <table>
            <thead><tr><th>Bil.</th><th>Tarikh</th><th>Check in</th><th>Check out</th><th>Status</th><th>Sebab lewat</th><th>Catatan</th></tr></thead>
            <tbody>
            <% int index = 0; for (Object item : records) { Map<?, ?> row = (Map<?, ?>) item; index++;
               LocalDateTime checkIn = reportDateTime(row.get("checkIn"));
               LocalDateTime checkOut = reportDateTime(row.get("checkOut"));
               String status = checkIn == null ? "Tiada check in" : (checkIn.toLocalTime().isAfter(java.time.LocalTime.of(8, 0)) ? "Lewat" : "Tepat masa");
            %>
                <tr>
                    <td><%= index %></td>
                    <td><%= row.get("date") == null ? "—" : ((java.sql.Date) row.get("date")).toLocalDate().format(dateFormat) %></td>
                    <td><%= reportTime(row.get("checkIn")) %></td>
                    <td><%= reportTime(row.get("checkOut")) %></td>
                    <td><%= status %></td>
                    <td><%= reportEscape(row.get("lateReason")) %></td>
                    <td><%= reportEscape(row.get("adminNote")) %></td>
                </tr>
            <% } if (records.isEmpty()) { %>
                <tr><td colspan="7" style="text-align:center">Tiada rekod kehadiran untuk staf ini pada bulan dipilih.</td></tr>
            <% } %>
            </tbody>
        </table>
        <p class="note">Ketepatan masa dikira berdasarkan waktu check in: sehingga 8:00 pagi dikira tepat masa; selepas 8:00 pagi dikira lewat. Laporan ini memaparkan rekod kehadiran yang wujud dalam sistem.</p>
        <div class="footer">Dokumen ini dijana oleh PKB Staff Management System.</div>
    </main>
<% if (Boolean.TRUE.equals(request.getAttribute("autoPrint"))) { %>
<script>window.addEventListener('load', function () { window.print(); });</script>
<% } %>
</body>
</html>
