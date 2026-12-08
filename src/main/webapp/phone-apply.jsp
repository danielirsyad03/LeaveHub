<%@ page contentType="text/html;charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%
    String applicantName = String.valueOf(request.getAttribute("name") == null ? "" : request.getAttribute("name"));
    String applicantPosition = String.valueOf(request.getAttribute("position") == null ? "" : request.getAttribute("position"));
    @SuppressWarnings("unchecked")
    List<Map<String, Object>> availableDevices = (List<Map<String, Object>>) request.getAttribute("devices");
    if (availableDevices == null) availableDevices = Collections.emptyList();
    java.util.function.Function<String,String> escape = value -> value == null ? "" : value.replace("&", "&amp;").replace("\"", "&quot;").replace("<", "&lt;").replace(">", "&gt;");
%>
<!DOCTYPE html>
<html lang="ms">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Permohonan Telefon Pintar - PKB</title>
    <link rel="stylesheet" href="<%= request.getContextPath() %>/css/style.css">
    <style>
        .phone-page{width:100%;max-width:1450px;margin:0 auto;box-sizing:border-box}
        .phone-page-header{display:flex;align-items:flex-start;justify-content:space-between;gap:24px;margin:0 0 24px}
        .phone-page-title h1{margin:0 0 7px;color:#172033;font-size:28px;line-height:1.2;font-weight:700;letter-spacing:-.4px}
        .phone-page-title p{margin:0;color:#7d8799;font-size:14px;line-height:1.5}
        .phone-card{overflow:hidden;background:#fff;border:1px solid #e5e8ee;border-radius:15px;box-shadow:0 8px 25px rgba(24,36,58,.04)}
        .phone-card-heading{padding:22px 26px;border-bottom:1px solid #edf0f4;background:linear-gradient(180deg,#fff,#fdfdfe)}
        .phone-card-heading h2{margin:0 0 5px;color:#263043;font-size:17px;font-weight:700}
        .phone-card-heading p{margin:0;color:#8490a1;font-size:12px;line-height:1.5}
        .phone-form-body{padding:24px 26px 28px}
        .form-section-title{display:flex;align-items:center;gap:10px;margin:0 0 16px;color:#303a4c;font-size:13px;font-weight:700}
        .form-section-title:before{content:"";width:4px;height:18px;border-radius:3px;background:#a51d30}
        .phone-grid{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:16px 20px;margin-bottom:26px}
        .phone-field label{display:block;margin:0 0 7px;color:#596477;font-size:11px;font-weight:650}
        .phone-field input,.phone-field select{display:block;width:100%;height:43px;box-sizing:border-box;padding:0 12px;border:1px solid #dce1e8;border-radius:8px;background:#fff;color:#303a4c;font:inherit;font-size:13px;outline:none;transition:border-color .18s,box-shadow .18s}
        .phone-field input:focus,.phone-field select:focus{border-color:#a51d30;box-shadow:0 0 0 3px rgba(165,29,48,.09)}
        .phone-field input[readonly],.phone-field select:disabled{background:#f6f7f9;color:#687386}
        .declaration{padding:16px 18px;border:1px solid #eee2c6;border-radius:10px;background:#fffaf0;color:#6d5c37;font-size:12px;line-height:1.7}
        .declaration strong{display:block;margin-bottom:6px;color:#6d5420;font-size:12px}
        .declaration-confirm{display:flex;align-items:flex-start;gap:9px;margin-top:12px;padding-top:11px;border-top:1px solid #eee2c6;color:#594b2c;font-size:11px;font-weight:700;line-height:1.5}
        .declaration-confirm input{width:16px;height:16px;flex:0 0 16px;margin:1px 0 0;accent-color:#a51d30}
        .form-footer{display:flex;align-items:center;justify-content:space-between;gap:14px;margin-top:22px}
        .form-note{margin:0;color:#8993a2;font-size:11px}
        .phone-btn{display:inline-flex;align-items:center;justify-content:center;min-height:40px;padding:0 16px;border:1px solid #a51d30;border-radius:8px;background:#a51d30;color:#fff;font-size:11px;font-weight:700;text-decoration:none;cursor:pointer;transition:background .18s,transform .18s}
        .phone-btn:hover{background:#861527;transform:translateY(-1px)}
        .phone-btn:disabled{opacity:.55;cursor:not-allowed;transform:none}
        .phone-btn.secondary{border-color:#dce1e8;background:#fff;color:#586477}
        @media(max-width:800px){.phone-grid{gap:14px}.phone-page-header{gap:16px}}
        @media(max-width:700px){.main-content{width:auto;max-width:100%;min-width:0;margin-left:0;padding:74px 13px 28px}.phone-page{width:100%;max-width:100%;padding:0}.phone-page-header{position:relative;display:block;min-height:48px;padding-right:100px;margin-bottom:18px}.phone-page-title{width:100%;min-width:0}.phone-page-title h1{font-size:23px;line-height:1.2}.phone-page-title p{font-size:13px;line-height:1.45}.phone-page-header>.header-actions{position:absolute;top:0;right:0;display:flex;align-items:center;gap:8px}.phone-grid{grid-template-columns:1fr;gap:13px}.phone-card-heading,.phone-form-body{padding:18px}.form-footer{align-items:stretch;flex-direction:column}.form-footer .phone-btn{width:100%;box-sizing:border-box}}
    </style>
</head>
<body>
<%@ include file="includes/sidebar.jspf" %>
<main class="main-content">
    <div class="phone-page">
        <header class="phone-page-header">
            <div class="phone-page-title">
                <h1>Permohonan Telefon Pintar</h1>
                <p>Lengkapkan butiran peranti dan pengakuan untuk dihantar kepada pihak pentadbiran.</p>
            </div>
            <div class="header-actions"><%@ include file="includes/header-actions.jspf" %></div>
        </header>

        <form class="phone-card" action="<%= request.getContextPath() %>/phone-apply" method="post">
            <div class="phone-card-heading">
                <h2>Perakuan Penggunaan Telefon Pintar</h2>
                <p>Hak milik Permodalan Kedah Berhad</p>
            </div>
            <div class="phone-form-body">
                <h3 class="form-section-title">Maklumat Pemohon</h3>
                <div class="phone-grid">
                    <div class="phone-field"><label for="applicant-name">Nama</label><input id="applicant-name" value="<%= escape.apply(applicantName) %>" readonly></div>
                    <div class="phone-field"><label for="identity-no">No. Kad Pengenalan</label><input id="identity-no" name="identity_no" maxlength="30" autocomplete="off" required></div>
                    <div class="phone-field"><label for="applicant-position">Jawatan</label><input id="applicant-position" value="<%= escape.apply(applicantPosition) %>" readonly></div>
                    <div class="phone-field"><label for="phone-no">No. Telefon</label><input id="phone-no" name="phone_no" maxlength="30" autocomplete="tel" required></div>
                </div>
                <h3 class="form-section-title">Maklumat Telefon Pintar</h3>
                <div class="phone-grid">
                    <div class="phone-field">
                        <label for="device-id">Model Telefon</label>
                        <select id="device-id" name="device_id" required <%= availableDevices.isEmpty() ? "disabled" : "" %>>
                            <option value=""><%= availableDevices.isEmpty() ? "Tiada peranti tersedia buat masa ini" : "Pilih model telefon" %></option>
                            <% for (Map<String, Object> device : availableDevices) { %>
                                <option value="<%= device.get("id") %>"><%= escape.apply(String.valueOf(device.get("device_model"))) %> · <%= escape.apply(String.valueOf(device.get("asset_code"))) %></option>
                            <% } %>
                        </select>
                    </div>
                    <div class="phone-field"><label for="purpose">Tujuan Penggunaan</label><input id="purpose" name="purpose" required></div>
                    <div class="phone-field"><label for="start-date">Tarikh Mula Penggunaan</label><input id="start-date" type="date" name="start_date" required></div>
                    <div class="phone-field"><label for="end-date">Tarikh Tamat Penggunaan</label><input id="end-date" type="date" name="end_date" required></div>
                </div>
                <% if (availableDevices.isEmpty()) { %>
                    <div class="declaration" style="margin-bottom:16px"><strong>Tiada peranti tersedia</strong>Sila hubungi pentadbiran. Telefon pintar syarikat akan dipaparkan di sini selepas didaftarkan dan ditetapkan sebagai tersedia.</div>
                <% } %>
                <div class="declaration">
                    <strong>Pengakuan Pemohon</strong>
                    Saya berjanji akan menjaga telefon pintar ini dengan baik, tidak meminjamkannya kepada orang lain, tidak menconteng, merosakkan atau menghilangkannya, menggunakannya hanya untuk tugasan rasmi PKB, dan memulangkannya apabila tidak lagi digunakan. Jika berlaku kehilangan atau kerosakan akibat kecuaian, saya bertanggungjawab atas kos pembaikan atau penggantian.
                    <label class="declaration-confirm"><input type="checkbox" name="acknowledge" value="yes" required> Saya mengesahkan pengakuan di atas dan bersetuju permohonan ini direkodkan atas nama akaun staf saya.</label>
                </div>
                <div class="form-footer">
                    <p class="form-note">Pastikan semua maklumat peranti diisi dengan tepat sebelum menghantar.</p>
                    <div style="display:flex;gap:9px;flex-wrap:wrap">
                        <a class="phone-btn secondary" href="<%= request.getContextPath() %>/my-phone-applications">Permohonan Saya</a>
                        <button class="phone-btn" type="submit" <%= availableDevices.isEmpty() ? "disabled" : "" %>>Hantar Permohonan</button>
                    </div>
                </div>
            </div>
        </form>
    </div>
</main>
</body>
</html>
