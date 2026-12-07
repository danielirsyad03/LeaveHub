<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="java.util.*" %>

<%!
private String srEsc(Object v) {
    return v == null ? "" : String.valueOf(v)
            .replace("&", "&amp;").replace("<", "&lt;")
            .replace(">", "&gt;").replace("\"", "&quot;")
            .replace("'", "&#39;");
}

private String srDate(Object v) {
    if (v == null) return "—";
    String s = String.valueOf(v);
    return s.matches("\\d{4}-\\d{2}-\\d{2}")
            ? s.substring(8) + "/" + s.substring(5, 7) + "/" + s.substring(0, 4)
            : s;
}

private String srType(Object v) {
    if (v == null) return "Lain-lain";
    switch (String.valueOf(v)) {
        case "PROMOTION": return "Kenaikan Pangkat";
        case "APPOINTMENT": return "Pelantikan";
        case "TRANSFER": return "Pertukaran";
        case "TRAINING": return "Latihan";
        case "AWARD": return "Anugerah";
        default: return "Lain-lain";
    }
}

private String srRole(Object v) {
    if (v == null) return "Staf";
    switch (String.valueOf(v).toUpperCase(java.util.Locale.ROOT)) {
        case "STAFF": return "Staf";
        case "HOD": return "Ketua Unit";
        case "MANAGEMENT": return "Pengurusan";
        case "HR": return "Pentadbir Sistem";
        default: return String.valueOf(v);
    }
}

private String srDepartment(Object v) {
    if (v == null) return "";
    switch (String.valueOf(v).toUpperCase(java.util.Locale.ROOT)) {
        case "PENTADBIRAN_KORPORAT": return "Pentadbiran dan Korporat";
        case "KEWANGAN": return "Kewangan";
        case "PEMBANGUNAN_PERNIAGAAN_OPERASI":
            return "Pembangunan Perniagaan dan Operasi";
        default: return String.valueOf(v).replace('_', ' ');
    }
}
%>

<%
if (!"HR".equalsIgnoreCase(String.valueOf(session.getAttribute("userRole")))) {
    response.sendError(403);
    return;
}

List<Map<String,Object>> staff =
        (List<Map<String,Object>>) request.getAttribute("staff");
if (staff == null) staff = Collections.emptyList();

List<Map<String,Object>> records =
        (List<Map<String,Object>>) request.getAttribute("records");
if (records == null) records = Collections.emptyList();

Map<String,Object> edit =
        (Map<String,Object>) request.getAttribute("editRecord");

int selected = request.getAttribute("selectedStaffId") == null
        ? 0 : (Integer) request.getAttribute("selectedStaffId");

String ctx = request.getContextPath();

String msg = String.valueOf(
        session.getAttribute("serviceRecordMessage") == null
                ? "" : session.getAttribute("serviceRecordMessage"));
String err = String.valueOf(
        session.getAttribute("serviceRecordError") == null
                ? "" : session.getAttribute("serviceRecordError"));

session.removeAttribute("serviceRecordMessage");
session.removeAttribute("serviceRecordError");

String[] types = {
    "PROMOTION", "APPOINTMENT", "TRANSFER",
    "TRAINING", "AWARD", "OTHER"
};
String[] labels = {
    "Kenaikan Pangkat", "Pelantikan", "Pertukaran",
    "Latihan", "Anugerah", "Lain-lain"
};
%>

<!DOCTYPE html>
<html lang="ms">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Rekod Perkhidmatan Staf - PKB</title>
    <link rel="stylesheet" href="<%=ctx%>/css/style.css">

    <style>
        .sr-page {
            width: 100%;
            max-width: none;
            margin: 0;
            padding: 0 0 35px;
            color: #3f4857;
            font-size: 13px;
        }

        .sr-head {
            position: relative;
            display: flex;
            align-items: flex-start;
            justify-content: space-between;
            gap: 25px;
            margin-bottom: 25px;
            padding-top: 0;
        }

        .sr-title {
            min-width: 0;
            padding-top: 0;
            padding-right: 245px;
        }

        .sr-title h1 {
            margin: 0 0 5px;
            color: #172033;
            font-size: 28px;
            font-weight: 700;
            line-height: 1.2;
        }

        .sr-title p {
            margin: 6px 0 0;
            color: #7b8799;
            font-size: 14px;
        }

        .sr-actions {
            position: absolute;
            top: -2px;
            right: 0;
            z-index: 20;
        }

        .sr-card {
            margin-bottom: 18px;
            background: #fff;
            border: 1px solid #e5e8ed;
            border-radius: 12px;
            box-shadow: 0 3px 12px rgba(31,41,61,.035);
            overflow: hidden;
        }

        .sr-card h2 {
            margin: 0;
            padding: 16px 20px;
            border-bottom: 1px solid #edf0f3;
            color: #283141;
            font-size: 17px;
            line-height: 1.35;
            font-weight: 650;
        }

        .sr-body {
            padding: 20px;
        }

        .sr-grid {
            display: grid;
            grid-template-columns: repeat(3, minmax(0, 1fr));
            gap: 14px;
        }

        .sr-field {
            display: flex;
            min-width: 0;
            flex-direction: column;
            gap: 6px;
        }

        .sr-field.wide {
            grid-column: 1 / -1;
        }

        .sr-field label {
            color: #424c5c;
            font-size: 12px;
            font-weight: 600;
        }

        .sr-field input,
        .sr-field select,
        .sr-field textarea,
        .sr-toolbar select {
            width: 100%;
            min-height: 38px;
            padding: 9px 11px;
            border: 1px solid #dce1e8;
            border-radius: 8px;
            background: #fff;
            color: #30394a;
            font: inherit;
        }

        .sr-field textarea {
            min-height: 86px;
            resize: vertical;
        }

        .sr-btn {
            display: inline-flex;
            align-items: center;
            justify-content: center;
            min-height: 38px;
            padding: 9px 15px;
            border: 1px solid transparent;
            border-radius: 7px;
            background: #8d1f2d;
            color: #fff;
            font-size: 12.5px;
            font-weight: 600;
            text-decoration: none;
            cursor: pointer;
        }

        .sr-btn.secondary {
            border-color: #e4e7ec;
            background: #f2f4f7;
            color: #465062;
        }

        .sr-form-actions {
            display: flex;
            gap: 9px;
            margin-top: 15px;
        }

        .sr-notice {
            margin-bottom: 16px;
            padding: 11px 14px;
            border: 1px solid #cfe7d8;
            border-radius: 8px;
            background: #eef8f2;
            color: #256847;
            font-size: 12.5px;
            font-weight: 500;
        }

        .sr-notice.error {
            border-color: #efced3;
            background: #fff1f2;
            color: #9f2f3a;
        }

        .sr-toolbar {
            display: flex;
            align-items: end;
            gap: 10px;
            flex-wrap: wrap;
            margin-bottom: 14px;
        }

        .sr-table-wrap {
            overflow: auto;
        }

        .sr-table {
            width: 100%;
            min-width: 740px;
            border-collapse: collapse;
        }

        .sr-table th,
        .sr-table td {
            padding: 12px 14px;
            border-bottom: 1px solid #edf0f3;
            text-align: left;
            vertical-align: middle;
            font-size: 12.5px;
        }

        .sr-table th {
            background: #f8f9fb;
            color: #697487;
            font-size: 11px;
            font-weight: 650;
            white-space: nowrap;
        }

        .sr-table td {
            color: #394354;
        }

        .sr-table tbody tr:hover {
            background: #fdfbfb;
        }

        .sr-table tr:last-child td {
            border: 0;
        }

        .sr-pill {
            display: inline-block;
            padding: 5px 9px;
            border-radius: 20px;
            background: #f6e9ec;
            color: #7e1020;
            font-size: 11px;
            white-space: nowrap;
        }

        .sr-empty {
            padding: 30px !important;
            color: #788294 !important;
            text-align: center;
        }

        .sr-row-actions {
            display: flex;
            align-items: center;
            gap: 10px;
            white-space: nowrap;
        }

        .sr-row-actions a {
            color: #8d1f2d;
            font-weight: 600;
            text-decoration: none;
        }

        .sr-row-actions form {
            margin: 0;
        }

        .sr-delete {
            padding: 0;
            border: 0;
            background: none;
            color: #a0353e;
            font: inherit;
            cursor: pointer;
        }

        @media (max-width: 760px) {
            .sr-grid {
                grid-template-columns: repeat(2, minmax(0, 1fr));
            }
        }

        @media (max-width: 700px) {
            .sr-head {
                display: block;
                padding-top: 54px;
            }

            .sr-title {
                padding-right: 0;
            }

            .sr-actions {
                top: 0;
                right: 0;
            }
        }

        @media (max-width: 600px) {
            .sr-page {
                padding-bottom: 24px;
            }

            .sr-title h1 {
                font-size: 23px;
            }

            .sr-title p {
                font-size: 12px;
            }

            .sr-body {
                padding: 15px;
            }

            .sr-grid {
                grid-template-columns: 1fr;
            }

            .sr-field.wide {
                grid-column: auto;
            }
        }
    </style>
</head>

<body>
<div class="app">
    <%@ include file="includes/sidebar.jspf" %>
    <main>
        <section class="sr-page">
            <header class="sr-head">
                <div class="sr-title">
                    <h1>Rekod Perkhidmatan Staf</h1>
                    <p>Urus kenaikan pangkat, pelantikan, pertukaran, latihan, anugerah dan rekod perkhidmatan lain.</p>
                </div>
                <div class="sr-actions">
                    <%@ include file="includes/header-actions.jspf" %>
                </div>
            </header>

            <% if (!msg.isBlank()) { %>
                <div class="sr-notice"><%=srEsc(msg)%></div>
            <% } %>
            <% if (!err.isBlank()) { %>
                <div class="sr-notice error"><%=srEsc(err)%></div>
            <% } %>

            <section class="sr-card">
                <h2><%=edit == null ? "Tambah Rekod Perkhidmatan" : "Kemas Kini Rekod"%></h2>
                <div class="sr-body">
                    <form method="post" action="<%=ctx%>/service-records">
                        <input type="hidden" name="action" value="save">
                        <% if (edit != null) { %>
                            <input type="hidden" name="id" value="<%=srEsc(edit.get("id"))%>">
                        <% } %>

                        <div class="sr-grid">
                            <div class="sr-field">
                                <label for="staffId">Nama staf *</label>
                                <select id="staffId" name="staffId" required>
                                    <option value="">Pilih staf</option>
                                    <% for (Map<String,Object> s : staff) {
                                        int sid = ((Number)s.get("id")).intValue();
                                        int chosen = edit == null
                                                ? selected
                                                : ((Number)edit.get("staff_id")).intValue();
                                    %>
                                        <option value="<%=sid%>" <%=chosen == sid ? "selected" : ""%>>
                                            <%=srEsc(s.get("name"))%> · <%=srRole(s.get("role"))%>
                                        </option>
                                    <% } %>
                                </select>
                            </div>

                            <div class="sr-field">
                                <label for="recordType">Jenis rekod *</label>
                                <select id="recordType" name="recordType" required>
                                    <% for (int i = 0; i < types.length; i++) { %>
                                        <option value="<%=types[i]%>"
                                            <%=edit != null && types[i].equals(edit.get("record_type"))
                                                    ? "selected" : ""%>>
                                            <%=labels[i]%>
                                        </option>
                                    <% } %>
                                </select>
                            </div>

                            <div class="sr-field">
                                <label for="recordDate">Tarikh berkuat kuasa *</label>
                                <input id="recordDate" name="recordDate" type="date" required
                                       value="<%=edit == null ? "" : srEsc(edit.get("record_date"))%>">
                            </div>

                            <div class="sr-field">
                                <label for="title">Tajuk / jawatan *</label>
                                <input id="title" name="title" maxlength="200" required
                                       value="<%=edit == null ? "" : srEsc(edit.get("title"))%>"
                                       placeholder="Contoh: Kenaikan ke Gred N29">
                            </div>

                            <div class="sr-field">
                                <label for="position">Jawatan / gred baharu</label>
                                <input id="position" name="position" maxlength="150"
                                       value="<%=edit == null ? "" : srEsc(edit.get("position"))%>">
                            </div>

                            <div class="sr-field">
                                <label for="referenceNo">No. surat rujukan</label>
                                <input id="referenceNo" name="referenceNo" maxlength="100"
                                       value="<%=edit == null ? "" : srEsc(edit.get("reference_no"))%>">
                            </div>

                            <div class="sr-field wide">
                                <label for="remarks">Catatan</label>
                                <textarea id="remarks" name="remarks" maxlength="3000"><%=edit == null ? "" : srEsc(edit.get("remarks"))%></textarea>
                            </div>
                        </div>

                        <div class="sr-form-actions">
                            <button class="sr-btn" type="submit">
                                <%=edit == null ? "Simpan Rekod" : "Simpan Perubahan"%>
                            </button>
                            <% if (edit != null) { %>
                                <a class="sr-btn secondary"
                                   href="<%=ctx%>/service-records?staffId=<%=selected%>">Batal</a>
                            <% } %>
                        </div>
                    </form>
                </div>
            </section>

            <section class="sr-card">
                <h2>Senarai Rekod Perkhidmatan</h2>
                <div class="sr-body">
                    <form class="sr-toolbar" method="get" action="<%=ctx%>/service-records">
                        <div class="sr-field">
                            <label for="filterStaff">Tapis mengikut staf</label>
                            <select id="filterStaff" name="staffId">
                                <option value="">Semua staf</option>
                                <% for (Map<String,Object> s : staff) {
                                    int sid = ((Number)s.get("id")).intValue();
                                %>
                                    <option value="<%=sid%>" <%=selected == sid ? "selected" : ""%>>
                                        <%=srEsc(s.get("name"))%>
                                    </option>
                                <% } %>
                            </select>
                        </div>
                        <button class="sr-btn" type="submit">Tapis</button>
                        <a class="sr-btn secondary" href="<%=ctx%>/service-records">Kosongkan</a>
                    </form>

                    <div class="sr-table-wrap">
                        <table class="sr-table">
                            <thead>
                            <tr>
                                <th>Staf</th>
                                <th>Jenis</th>
                                <th>Tarikh</th>
                                <th>Tajuk</th>
                                <th>Jawatan / gred</th>
                                <th>Rujukan</th>
                                <th>Tindakan</th>
                            </tr>
                            </thead>
                            <tbody>
                            <% if (records.isEmpty()) { %>
                                <tr>
                                    <td class="sr-empty" colspan="7">Belum ada rekod perkhidmatan.</td>
                                </tr>
                            <% } else {
                                for (Map<String,Object> r : records) {
                            %>
                                <tr>
                                    <td>
                                        <strong><%=srEsc(r.get("staff_name"))%></strong><br>
                                        <small><%=srEsc(srDepartment(r.get("department")))%></small>
                                    </td>
                                    <td><span class="sr-pill"><%=srType(r.get("record_type"))%></span></td>
                                    <td><%=srDate(r.get("record_date"))%></td>
                                    <td>
                                        <strong><%=srEsc(r.get("title"))%></strong>
                                        <% if (r.get("remarks") != null) { %>
                                            <br><small><%=srEsc(r.get("remarks"))%></small>
                                        <% } %>
                                    </td>
                                    <td><%=r.get("position") == null ? "—" : srEsc(r.get("position"))%></td>
                                    <td><%=r.get("reference_no") == null ? "—" : srEsc(r.get("reference_no"))%></td>
                                    <td>
                                        <div class="sr-row-actions">
                                            <a href="<%=ctx%>/service-records?staffId=<%=r.get("staff_id")%>&amp;edit=<%=r.get("id")%>">Ubah</a>
                                            <form method="post" action="<%=ctx%>/service-records"
                                                  onsubmit="return confirm('Padam rekod ini?')">
                                                <input type="hidden" name="action" value="delete">
                                                <input type="hidden" name="id" value="<%=r.get("id")%>">
                                                <input type="hidden" name="staffId" value="<%=r.get("staff_id")%>">
                                                <button class="sr-delete" type="submit">Padam</button>
                                            </form>
                                        </div>
                                    </td>
                                </tr>
                            <% }
                            } %>
                            </tbody>
                        </table>
                    </div>
                </div>
            </section>
        </section>
    </main>
</div>
</body>
</html>