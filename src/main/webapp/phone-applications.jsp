<%@ page contentType="text/html;charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%!
    private String phoneEsc(Object value) {
        if (value == null) return "";
        return String.valueOf(value).replace("&", "&amp;").replace("\"", "&quot;").replace("<", "&lt;").replace(">", "&gt;").replace("'", "&#39;");
    }
%>
<%
    @SuppressWarnings("unchecked")
    List<Map<String,Object>> apps = (List<Map<String,Object>>) request.getAttribute("applications");
    boolean admin = Boolean.TRUE.equals(request.getAttribute("admin"));
    int total = apps == null ? 0 : apps.size(), pending = 0, approved = 0, rejected = 0;
    if (apps != null) for (Map<String,Object> app : apps) {
        String state = String.valueOf(app.get("status"));
        if ("PENDING".equals(state)) pending++;
        else if ("APPROVED".equals(state)) approved++;
        else if ("REJECTED".equals(state)) rejected++;
    }
%>
<!DOCTYPE html>
<html lang="ms">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title><%= admin ? "Kelulusan" : "Permohonan Saya" %> Telefon Pintar - PKB</title>
    <link rel="stylesheet" href="<%= request.getContextPath() %>/css/style.css">
    <style>
        .phone-page{width:100%;max-width:1450px;margin:0 auto;box-sizing:border-box}
        .phone-page-header{display:flex;align-items:flex-start;justify-content:space-between;gap:24px;margin:0 0 24px}
        .phone-page-title h1{margin:0 0 7px;color:#172033;font-size:28px;line-height:1.2;font-weight:700;letter-spacing:-.4px}
        .phone-page-title p{margin:0;color:#7d8799;font-size:14px;line-height:1.5}
        .phone-btn{display:inline-flex;align-items:center;justify-content:center;min-height:39px;padding:0 14px;border:1px solid #a51d30;border-radius:8px;background:#a51d30;color:#fff;font-size:11px;font-weight:700;text-decoration:none;cursor:pointer;white-space:nowrap}
        .phone-btn:hover{background:#861527}
        .phone-btn.secondary{border-color:#dce1e8;background:#fff;color:#596477}
        .phone-summary{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:14px;margin:0 0 20px}
        .summary-card{display:flex;flex-direction:column;gap:6px;min-height:96px;padding:17px 18px;border:1px solid #e3e7ed;border-radius:12px;background:#fff;text-decoration:none;box-shadow:0 5px 16px rgba(27,39,61,.035)}
        .summary-label{color:#818b9b;font-size:10px;font-weight:700;letter-spacing:.45px;text-transform:uppercase}
        .summary-value{color:#202b3e;font-size:25px;font-weight:750;line-height:1}
        .summary-help{color:#8d96a4;font-size:10px}
        .list-panel{overflow:hidden;border:1px solid #e3e7ed;border-radius:13px;background:#fff;box-shadow:0 7px 22px rgba(27,39,61,.035)}
        .list-panel-header{display:flex;align-items:center;justify-content:space-between;gap:18px;padding:18px 21px;border-bottom:1px solid #edf0f4}
        .list-panel-header h2{margin:0 0 4px;color:#283347;font-size:15px}
        .list-panel-header p{margin:0;color:#8791a0;font-size:11px}
        .phone-application{padding:19px 21px;border-bottom:1px solid #edf0f4}
        .phone-application:last-child{border-bottom:0}
        .application-top{display:flex;align-items:flex-start;justify-content:space-between;gap:18px}
        .application-title{min-width:0}
        .application-title h3{margin:0 0 5px;color:#303a4c;font-size:14px;line-height:1.4}
        .application-number{color:#9099a7;font-size:10px}
        .status-badge{display:inline-flex;align-items:center;gap:6px;padding:6px 10px;border-radius:20px;font-size:10px;font-weight:700;white-space:nowrap}
        .status-badge:before{content:"";width:6px;height:6px;border-radius:50%;background:currentColor}
        .status-pending{background:#fff6e5;color:#a56d0b}.status-approved{background:#eaf7ef;color:#27845b}.status-rejected{background:#fff0f1;color:#b83a46}
        .application-details{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:12px;margin-top:16px;padding:14px;background:#f8f9fb;border-radius:9px}
        .detail-label{display:block;margin-bottom:5px;color:#919aaa;font-size:9px;font-weight:700;letter-spacing:.35px;text-transform:uppercase}
        .detail-value{color:#465064;font-size:11px;line-height:1.5;overflow-wrap:anywhere}
        .application-purpose{margin:13px 0 0;color:#626d7e;font-size:11px;line-height:1.55}
        .application-actions{display:flex;align-items:center;justify-content:flex-end;gap:9px;margin-top:14px}
        .review-form{display:flex;align-items:center;gap:8px;width:100%}
        .review-form input{flex:1;min-width:100px;height:37px;padding:0 10px;border:1px solid #dce1e8;border-radius:7px;font:inherit;font-size:11px}
        .review-form .approve{border-color:#27845b;background:#27845b}.review-form .approve:hover{background:#1e6d4a}
        .review-form .reject{border-color:#e2bfc4;background:#fff;color:#a52f3b}.review-form .reject:hover{background:#fff5f6}
        .decision-note{margin:12px 0 0;padding:10px 12px;border-left:3px solid #d8dde5;background:#f8f9fb;color:#687386;font-size:11px;line-height:1.5}
        .empty-state{padding:56px 20px;text-align:center}
        .empty-icon{width:54px;height:54px;display:grid;place-items:center;margin:0 auto 14px;border:1px solid #f0dce0;border-radius:16px;background:#fff5f6;color:#a51d30}
        .empty-icon svg{width:24px;height:24px;fill:none;stroke:currentColor;stroke-width:1.7;stroke-linecap:round;stroke-linejoin:round}
        .empty-state h3{margin:0 0 6px;color:#303a4c;font-size:15px}
        .empty-state p{max-width:410px;margin:0 auto 17px;color:#8791a0;font-size:11px;line-height:1.6}
        @media(max-width:950px){.phone-summary{grid-template-columns:repeat(2,minmax(0,1fr))}.application-details{grid-template-columns:repeat(2,minmax(0,1fr))}}
        @media(max-width:700px){.main-content{width:auto;max-width:100%;min-width:0;margin-left:0;padding:74px 13px 28px}.phone-page{width:100%;max-width:100%;padding:0}.phone-page-header{position:relative;display:block;min-height:48px;padding-right:100px;margin-bottom:18px}.phone-page-title{width:100%;min-width:0}.phone-page-title h1{font-size:23px;line-height:1.2}.phone-page-title p{font-size:13px;line-height:1.45}.phone-page-header>.header-actions{position:absolute;top:0;right:0;display:flex;align-items:center;gap:8px}.phone-page-tools{margin-top:14px}.phone-summary{grid-template-columns:repeat(2,minmax(0,1fr));gap:9px;margin-bottom:14px}.summary-card{min-height:78px;padding:12px}.summary-value{font-size:22px}.list-panel-header{align-items:flex-start;padding:15px}.phone-application{padding:15px}.application-top{flex-direction:column;gap:10px}.application-details{grid-template-columns:repeat(2,minmax(0,1fr));gap:10px;padding:11px}.application-actions,.review-form{flex-wrap:wrap}.review-form input{flex-basis:100%}.review-form .phone-btn{flex:1}}
    </style>
</head>
<body>
<%@ include file="includes/sidebar.jspf" %>
<main class="main-content">
    <div class="phone-page">
        <header class="phone-page-header">
            <div class="phone-page-title">
                <h1><%= admin ? "Kelulusan Permohonan Telefon Pintar" : "Permohonan Telefon Pintar Saya" %></h1>
                <p><%= admin ? "Semak butiran permohonan staf dan rekod keputusan pentadbiran." : "Semak status, butiran dan borang permohonan telefon pintar anda." %></p>
            </div>
            <% if (!admin) { %><div class="phone-page-tools"><a class="phone-btn" href="<%= request.getContextPath() %>/phone-apply">+ Permohonan Baharu</a></div><% } %>
            <div class="header-actions"><%@ include file="includes/header-actions.jspf" %></div>
        </header>

        <section class="phone-summary" aria-label="Ringkasan permohonan">
            <div class="summary-card"><span class="summary-label">Jumlah Permohonan</span><span class="summary-value"><%= total %></span><span class="summary-help">Semua rekod permohonan</span></div>
            <div class="summary-card"><span class="summary-label">Menunggu Tindakan</span><span class="summary-value"><%= pending %></span><span class="summary-help">Sedang diproses</span></div>
            <div class="summary-card"><span class="summary-label">Diluluskan</span><span class="summary-value"><%= approved %></span><span class="summary-help">Permohonan yang diluluskan</span></div>
            <div class="summary-card"><span class="summary-label">Tidak Diluluskan</span><span class="summary-value"><%= rejected %></span><span class="summary-help">Permohonan yang ditolak</span></div>
        </section>

        <section class="list-panel">
            <div class="list-panel-header">
                <div><h2><%= admin ? "Senarai Permohonan Staf" : "Sejarah Permohonan" %></h2><p><%= admin ? "Permohonan yang menunggu keputusan dipaparkan terlebih dahulu." : "Status permohonan telefon pintar anda." %></p></div>
            </div>
            <% if (apps == null || apps.isEmpty()) { %>
                <div class="empty-state">
                    <div class="empty-icon"><svg viewBox="0 0 24 24"><rect x="7" y="2" width="10" height="20" rx="2"></rect><path d="M11 18h2"></path></svg></div>
                    <h3><%= admin ? "Tiada permohonan untuk diproses" : "Belum ada permohonan" %></h3>
                    <p><%= admin ? "Permohonan baharu daripada staf akan dipaparkan di sini." : "Permohonan telefon pintar yang anda hantar akan dipaparkan di sini bersama status dan borang cetakan." %></p>
                    <% if (!admin) { %><a class="phone-btn" href="<%= request.getContextPath() %>/phone-apply">Mulakan Permohonan</a><% } %>
                </div>
            <% } else { for (Map<String,Object> app : apps) {
                String state = String.valueOf(app.get("status"));
                String stateLabel = "PENDING".equals(state) ? "Menunggu Tindakan" : "APPROVED".equals(state) ? "Diluluskan" : "Tidak Diluluskan";
                String stateClass = "PENDING".equals(state) ? "status-pending" : "APPROVED".equals(state) ? "status-approved" : "status-rejected";
            %>
                <article class="phone-application">
                    <div class="application-top">
                        <div class="application-title">
                            <h3><%= phoneEsc(app.get("applicant_name")) %> · <%= phoneEsc(app.get("device_model")) %></h3>
                            <span class="application-number">No. Permohonan: <%= phoneEsc(app.get("application_no")) %></span>
                        </div>
                        <span class="status-badge <%= stateClass %>"><%= stateLabel %></span>
                    </div>
                    <div class="application-details">
                        <div><span class="detail-label">No. Kad Pengenalan</span><span class="detail-value"><%= phoneEsc(app.get("identity_no")) %></span></div>
                        <div><span class="detail-label">No. Siri (S/N)</span><span class="detail-value"><%= phoneEsc(app.get("serial_no")) %></span></div>
                        <div><span class="detail-label">No. IMEI</span><span class="detail-value"><%= phoneEsc(app.get("imei")) %></span></div>
                        <div><span class="detail-label">Tempoh Penggunaan</span><span class="detail-value"><%= phoneEsc(app.get("start_date")) %> hingga <%= phoneEsc(app.get("end_date")) %></span></div>
                    </div>
                    <p class="application-purpose"><strong>Tujuan:</strong> <%= phoneEsc(app.get("purpose")) %></p>
                    <% if (admin && "PENDING".equals(state)) { %>
                        <div class="application-actions">
                            <form class="review-form" method="post" action="<%= request.getContextPath() %>/phone-approval">
                                <input type="hidden" name="id" value="<%= phoneEsc(app.get("id")) %>">
                                <input name="remarks" maxlength="1000" aria-label="Catatan pentadbiran" placeholder="Catatan pentadbiran (jika ada)">
                                <button class="phone-btn approve" name="action" value="approve">Luluskan</button>
                                <button class="phone-btn reject" name="action" value="reject">Tolak</button>
                            </form>
                            <a class="phone-btn secondary" href="<%= request.getContextPath() %>/phone-print?id=<%= phoneEsc(app.get("id")) %>">Cetak</a>
                        </div>
                    <% } else { %>
                        <div class="application-actions"><a class="phone-btn secondary" href="<%= request.getContextPath() %>/phone-print?id=<%= phoneEsc(app.get("id")) %>">Cetak Borang</a></div>
                        <% if (app.get("admin_remarks") != null && !String.valueOf(app.get("admin_remarks")).isBlank()) { %><p class="decision-note"><strong>Catatan pentadbiran:</strong> <%= phoneEsc(app.get("admin_remarks")) %></p><% } %>
                    <% } %>
                </article>
            <% }} %>
        </section>
    </div>
</main>
</body>
</html>
