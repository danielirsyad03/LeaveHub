<%@ page contentType="text/html;charset=UTF-8" %>

<%!
    private String htmlEscape(Object value) {
        if (value == null) {
            return "";
        }

        return String.valueOf(value)
                .replace("&", "&amp;")
                .replace("\"", "&quot;")
                .replace("'", "&#39;")
                .replace("<", "&lt;")
                .replace(">", "&gt;");
    }

    private String departmentName(String department) {
        if (department == null || department.isBlank()) {
            return "";
        }
        return department;
    }

    private String roleName(String role) {
        if (role == null) {
            return "";
        }

        switch (role.toUpperCase()) {
            case "HOD":
                return "Staf";

            case "MANAGEMENT":
                return "Pengurusan";

            case "HR":
                return "Pentadbir Sistem";

            default:
                return "Staf";
        }
    }

    private java.util.Map<String, Object> findBalance(
            java.util.List<java.util.Map<String, Object>> balances,
            int leaveTypeId) {

        if (balances == null) {
            return null;
        }

        for (java.util.Map<String, Object> b : balances) {

            Object id = b.get("leaveTypeId");

            if (id instanceof Number &&
                ((Number) id).intValue() == leaveTypeId) {
                return b;
            }
        }

        return null;
    }
%>

<%
    // =========================================================
    // SESSION
    // =========================================================

    String role = (String) session.getAttribute("userRole");
    String name = (String) session.getAttribute("userName");

    if (session.getAttribute("userId") == null ||
        name == null ||
        name.isBlank()) {

        response.sendRedirect(request.getContextPath() + "/");
        return;
    }

    if (role == null || !"HR".equalsIgnoreCase(role.trim())) {
        response.sendError(HttpServletResponse.SC_FORBIDDEN);
        return;
    }

    // =========================================================
    // DATA
    // =========================================================

    @SuppressWarnings("unchecked")
    java.util.List<java.util.Map<String, Object>> staff =
        (java.util.List<java.util.Map<String, Object>>)
        request.getAttribute("staff");

    @SuppressWarnings("unchecked")
    java.util.List<java.util.Map<String, Object>> hods =
        (java.util.List<java.util.Map<String, Object>>)
        request.getAttribute("hods");

    @SuppressWarnings("unchecked")
    java.util.List<java.util.Map<String, Object>> departments =
        (java.util.List<java.util.Map<String, Object>>) request.getAttribute("departments");

    @SuppressWarnings("unchecked")
    java.util.List<java.util.Map<String, Object>> leaveTypes =
        (java.util.List<java.util.Map<String, Object>>)
        request.getAttribute("leaveTypes");

    Object currentYearObj = request.getAttribute("currentYear");

    int currentYear =
        currentYearObj instanceof Number
            ? ((Number) currentYearObj).intValue()
            : java.time.Year.now().getValue();

    String temporaryPassword =
        (String) session.getAttribute("temporaryPassword");

    String temporaryEmail =
        (String) session.getAttribute("temporaryEmail");

    boolean temporaryPasswordReset =
        Boolean.TRUE.equals(session.getAttribute("temporaryPasswordReset"));

    String success = request.getParameter("success");
    String error = request.getParameter("error");

    // =========================================================
    // COUNTS
    // =========================================================

    int totalUsers = 0;

    int staffCount = 0;
    int hodCount = 0;
    int managementCount = 0;

    if (staff != null) {

        for (java.util.Map<String, Object> user : staff) {

            if (!Boolean.TRUE.equals(user.get("isActive"))) {
                continue;
            }

            totalUsers++;

            String userRole =
                user.get("role") == null
                    ? ""
                    : String.valueOf(user.get("role"));

            if ("STAFF".equalsIgnoreCase(userRole) || "HOD".equalsIgnoreCase(userRole)) {
                staffCount++;
            } else if ("MANAGEMENT".equalsIgnoreCase(userRole)) {
                managementCount++;
            }
            if (Boolean.TRUE.equals(user.get("canBeLeaveApprover"))) hodCount++;
        }
    }
%>

<!DOCTYPE html>
<html lang="ms">

<head>

<meta charset="UTF-8">

<meta
    name="viewport"
    content="width=device-width, initial-scale=1.0"
>

<title>Pengurusan Staf - PKB</title>

<link
    rel="stylesheet"
    href="<%= request.getContextPath() %>/css/style.css?v=20260915-staff-fit"
>

<style>
*{box-sizing:border-box}
html,body{max-width:100%;overflow-x:hidden}

.staff-management-page{width:100%;max-width:100%;min-width:0;font-size:13px;color:#536075}
.staff-page-header{display:flex;align-items:flex-start;justify-content:space-between;gap:16px;margin-bottom:20px}
.staff-page-title h1{margin:0 0 7px;color:#172033;font-size:28px;font-weight:700;line-height:1.2;letter-spacing:-.3px}
.staff-page-title p{margin:0;color:#8590a3;font-size:14px;line-height:1.5}

/* Alert */
.staff-alert{margin-bottom:16px;padding:12px 14px;border-radius:10px;font-size:13px;line-height:1.5}
.staff-alert.error{background:#fff0f2;color:#a72d39;border:1px solid #efcdd2}
.staff-alert.success{background:#eaf8f1;color:#20744b;border:1px solid #ceeadd}

/* Temporary password */
.temporary-password-card{margin-bottom:18px;padding:17px;background:linear-gradient(135deg,#fffaf2,#fff);border:1px solid #eadcb9;border-radius:14px}
.temporary-password-card h3{margin:0 0 6px;color:#5f4916;font-size:17px;font-weight:600}
.temporary-password-card>p{margin:0 0 12px;color:#857754;font-size:13px}
.temporary-credentials{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:10px;margin-bottom:12px}
.temporary-credential{padding:11px 13px;background:#fff;border:1px solid #eee3c9;border-radius:9px}
.temporary-credential span{display:block;margin-bottom:4px;color:#9b8a61;font-size:11px;font-weight:500;text-transform:uppercase}
.temporary-credential strong{color:#453d2a;font-size:14px;font-weight:600}
.temp-password{font-family:Consolas,monospace;letter-spacing:.5px}

/* Summary */
.staff-summary{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:12px;width:100%;margin-bottom:18px}
.staff-summary-card{position:relative;min-width:0;min-height:94px;padding:15px 16px;background:#fff;border:1px solid #e4e7ed;border-radius:13px;box-shadow:0 4px 14px rgba(27,36,53,.04);overflow:hidden}
.staff-summary-card:before{content:"";position:absolute;left:0;top:12px;bottom:12px;width:3px;border-radius:0 4px 4px 0;background:linear-gradient(180deg,#8d1f2d,#d5a12b)}
.staff-summary-card span{display:block;color:#758095;font-size:11.5px;font-weight:500;text-transform:uppercase}
.staff-summary-card strong{display:block;margin-top:7px;color:#172033;font-size:25px;font-weight:600;line-height:1}
.staff-summary-card small{display:block;margin-top:8px;color:#929bad;font-size:11.5px}
.department-admin-card{margin:0 0 18px;padding:17px 19px;background:#fff;border:1px solid #e5e8ed;border-radius:14px;box-shadow:0 4px 16px rgba(31,41,61,.035)}
.department-admin-head{display:flex;align-items:center;justify-content:space-between;gap:16px;margin-bottom:13px}
.department-admin-head h2{margin:0 0 4px;color:#172033;font-size:17px;font-weight:600}
.department-admin-head p,.department-admin-note{margin:0;color:#8993a5;font-size:12px}
.department-add-form,.department-edit-form{display:flex;align-items:center;gap:8px;flex-wrap:wrap}
.department-add-form input,.department-edit-form input{min-height:36px;padding:7px 10px;border:1px solid #dfe3e9;border-radius:8px;color:#364052;font:400 12px inherit}
.department-add-form input{min-width:220px}
.department-list{display:flex;flex-direction:column;gap:8px;margin-top:12px}
.department-row{display:flex;align-items:center;justify-content:space-between;gap:12px;padding:9px 10px;background:#fafbfc;border:1px solid #edf0f3;border-radius:9px}
.department-edit-form{flex:1}.department-edit-form input{width:min(420px,100%)}
.department-delete-form{margin:0}
.staff-permission-row{display:grid;grid-template-columns:minmax(190px,1.3fr) minmax(130px,.7fr) minmax(270px,1.4fr) auto;align-items:center}
.staff-permission-name{display:flex;flex-direction:column;gap:3px;min-width:0;color:#263247;font-size:13px}
.staff-permission-name small{color:#8993a5;font-size:11px}
.staff-permission-row label{display:flex;align-items:center;gap:7px;color:#4b5567;font-size:12px}
.staff-permission-row input[type=checkbox]{accent-color:#8d1f2d}
.permission-select-grid{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:16px;margin-top:14px}
.permission-role-card{min-width:0;padding:15px;background:#fbfcfd;border:1px solid #e8ebf0;border-radius:11px}
.permission-role-head{display:flex;align-items:center;justify-content:space-between;gap:10px;margin-bottom:11px;color:#263247;font-size:13px;font-weight:600}
.permission-picker{position:relative}
.permission-picker input[type=search]{width:100%;height:39px;padding:8px 11px;border:1px solid #dfe3e9;border-radius:8px;background:#fff;color:#364052;font:400 13px inherit;outline:none}
.permission-picker input[type=search]:focus{border-color:#aeb8c7;box-shadow:0 0 0 3px rgba(141,31,45,.08)}
.permission-suggestions{display:none;position:absolute;z-index:10;top:calc(100% + 4px);left:0;right:0;max-height:220px;overflow:auto;padding:4px;background:#fff;border:1px solid #e1e5eb;border-radius:8px;box-shadow:0 8px 20px rgba(31,41,61,.12)}
.permission-suggestions.open{display:block}
.permission-suggestion{display:block;width:100%;padding:8px 9px;border:0;border-radius:5px;background:transparent;text-align:left;color:#364052;font:400 12px inherit;cursor:pointer}
.permission-suggestion:hover,.permission-suggestion:focus{background:#f4f5f7;outline:none}
.permission-no-results{padding:9px;color:#8993a5;font-size:12px}
.permission-selected{display:flex;flex-wrap:wrap;gap:7px;min-height:36px;margin-top:10px}
.permission-chip{display:inline-flex;align-items:center;gap:7px;max-width:100%;padding:6px 8px 6px 10px;border:1px solid #ead6d9;border-radius:20px;background:#fff7f7;color:#76202c;font-size:11px}
.permission-chip span{overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
.permission-chip button{flex:0 0 auto;width:18px;height:18px;min-height:0;padding:0;border:0;border-radius:50%;background:transparent;color:#76202c;font-size:15px;line-height:18px;cursor:pointer}
.permission-empty{align-self:center;color:#9aa3b2;font-size:11px}
.permission-select-actions{display:flex;justify-content:flex-end;align-items:center;gap:12px;margin-top:14px}

/* Main card */
.staff-shell{width:100%;max-width:100%;min-width:0;background:#fff;border:1px solid #e5e8ed;border-radius:16px;box-shadow:0 6px 22px rgba(31,41,61,.04);overflow:hidden}
.staff-shell-header{display:flex;align-items:center;justify-content:space-between;gap:16px;padding:17px 19px;border-bottom:1px solid #e9ecf1}
.staff-shell-title h2{margin:0 0 5px;color:#172033;font-size:19px;font-weight:600;line-height:1.3}
.staff-shell-title p{margin:0;color:#8993a5;font-size:13px;line-height:1.4}
.staff-header-actions{display:flex;align-items:center;gap:9px;flex-wrap:wrap}

/* Buttons */
.staff-btn{display:inline-flex;align-items:center;justify-content:center;gap:5px;min-height:38px;padding:9px 14px;border-radius:8px;font:500 12.5px/1.2 inherit;text-decoration:none;white-space:nowrap;cursor:pointer;transition:.15s ease}
.staff-btn.primary{background:#9c1f30;color:#fff;border:1px solid #9c1f30;box-shadow:0 4px 11px rgba(141,31,45,.14)}
.staff-btn.primary:hover{background:#7d1927;border-color:#7d1927}
.staff-btn.secondary{background:#fff;color:#687284;border:1px solid #dfe3e9}
.staff-btn.secondary:hover{background:#fff7f8;color:#8d1f2d;border-color:#dab7bd}
.staff-btn.print,.staff-btn.gold{background:#fff8e8;color:#85600f;border:1px solid #ead8a5}
.staff-btn.print:hover,.staff-btn.gold:hover{background:#fff2cf;border-color:#d5a12b}
.staff-btn.danger{background:#fff0f2;color:#a72d39;border:1px solid #efcbd0}
.staff-btn.danger:hover{background:#fde3e6}
.staff-header-actions .staff-btn{min-height:40px;padding:10px 15px;font-size:13px}

/* Toolbar/search */
.staff-toolbar{display:flex;align-items:center;justify-content:space-between;gap:12px;padding:11px 18px;background:#fafbfc;border-bottom:1px solid #e9ecf1}
.staff-toolbar-actions{display:flex;align-items:center;justify-content:flex-end;gap:10px;min-width:0}
.staff-count{color:#8993a5;font-size:12.5px}
.staff-count strong{color:#8d1f2d;font-weight:600}
.staff-search{position:relative;width:min(360px,48%)}
.staff-search span{position:absolute;left:12px;top:50%;transform:translateY(-50%);color:#98a2b3;font-size:13px;pointer-events:none}
.staff-search input{width:100%;height:40px;padding:0 12px 0 35px;background:#fff;border:1px solid #dfe3e9;border-radius:8px;color:#333d50;font:400 13px inherit;outline:none}
.staff-search input::placeholder{color:#99a3b5}
.staff-search input:focus,.staff-form-group input:focus,.staff-form-group select:focus{border-color:#a84754;box-shadow:0 0 0 3px rgba(141,31,45,.08)}

/* Table */
.staff-table-wrap{width:100%;max-width:100%;overflow-x:hidden}
.staff-table{width:100%;min-width:0;table-layout:fixed;border-collapse:collapse}
.staff-table th:nth-child(1),.staff-table td:nth-child(1){width:14%}
.staff-table th:nth-child(2),.staff-table td:nth-child(2){width:9%}
.staff-table th:nth-child(3),.staff-table td:nth-child(3){width:9%}
.staff-table th:nth-child(4),.staff-table td:nth-child(4){width:10%}
.staff-table th:nth-child(5),.staff-table td:nth-child(5){width:10%}
.staff-table th:nth-child(6),.staff-table td:nth-child(6){width:13%}
.staff-table th:nth-child(7),.staff-table td:nth-child(7){width:17%}
.staff-table th:nth-child(8),.staff-table td:nth-child(8){width:8%}
.staff-table th:nth-child(9),.staff-table td:nth-child(9){width:10%}.staff-table thead th{padding:12px 8px;background:#f8f9fb;border-bottom:1px solid #e8ebef;color:#68758a;font-size:11.5px;font-weight:600;line-height:1.3;text-align:left;text-transform:uppercase}
.staff-table tbody td{padding:10px 7px;border-bottom:1px solid #edf0f3;color:#536075;font-size:12px;font-weight:400;line-height:1.4;vertical-align:middle;overflow-wrap:anywhere}
.staff-table tbody tr:hover{background:#fdfafa}
.staff-table tbody tr:last-child td{border-bottom:0}
.staff-name strong{display:block;color:#172033;font-size:12.5px;font-weight:600;line-height:1.35}
.staff-email{display:block;margin-top:3px;color:#8490a3;font-size:11.5px;line-height:1.4}
.inactive-account-label{display:inline-block;margin-top:4px;color:#a72d39;font-size:10px;font-weight:500}
.position-text{display:block;font-size:12px;line-height:1.4}
.staff-role-badge{display:inline;color:#536075;font-size:12px;font-weight:400;line-height:1.4;text-align:left}
.department-badge{display:inline;color:#536075;font-size:12px;font-weight:400;line-height:1.4}
.staff-actions{display:flex;align-items:center;gap:6px;flex-wrap:wrap}
.staff-actions form{min-width:0;margin:0}
.staff-table .staff-btn{width:auto;min-width:0;min-height:28px;padding:5px 7px;font-family:inherit;font-size:10px;font-weight:400;line-height:1.15;white-space:normal;overflow-wrap:normal}
.staff-table td:nth-child(8) .staff-btn.gold{width:auto;min-height:28px;padding:5px 7px;font-size:10px;font-weight:400}
.staff-table .staff-btn.gold{max-width:none}
.staff-approver-form{display:flex;flex-direction:column;align-items:stretch;gap:4px;min-width:0}
.staff-approver-form label{color:#758095;font-size:10px;font-weight:600;text-transform:uppercase}
.staff-approver-form select{width:100%;min-width:0;height:30px;padding:4px 5px;border:1px solid #dfe3e9;border-radius:7px;background:#fff;color:#536075;font:400 10px inherit}
.staff-approver-form input[type=date]{width:100%;min-width:0;height:30px;padding:4px 5px;border:1px solid #dfe3e9;border-radius:7px;background:#fff;color:#536075;font:400 10px inherit}
.staff-print-filters{display:flex;align-items:center;gap:7px;flex-wrap:wrap;margin-left:auto}
.staff-print-filters select{height:34px;max-width:200px;padding:5px 8px;border:1px solid #dfe3e9;border-radius:8px;background:#fff;color:#566173;font:400 11px inherit}
.staff-print-filters .staff-btn{min-height:34px;padding:7px 10px;font-size:11px}

/* Empty */
.staff-empty{padding:45px 20px!important;text-align:center}
.staff-empty-icon{width:48px;height:48px;display:grid;place-items:center;margin:0 auto 11px;border-radius:14px;background:linear-gradient(135deg,#fff0f2,#fff8e8);border:1px solid #f0dce0;color:#8d1f2d;font-size:19px}
.staff-empty strong{display:block;color:#374052;font-size:14px;font-weight:600}
.staff-empty p{margin:5px 0 0;color:#929aa8;font-size:12px}
.staff-no-search{display:none;padding:30px 20px;border-top:1px solid #eef0f4;color:#8992a1;font-size:12px;text-align:center}

/* Modal */
.staff-modal{position:fixed;inset:0;z-index:1000;display:none;align-items:center;justify-content:center;padding:20px;background:rgba(20,29,47,.48);backdrop-filter:blur(2px)}
.staff-modal.show{display:flex}
.staff-modal-box{width:100%;max-width:620px;max-height:90vh;overflow-y:auto;background:#fff;border-radius:17px;box-shadow:0 24px 60px rgba(20,29,47,.22)}
.staff-modal-box.balance-modal-box{max-width:920px}
.staff-modal-header{display:flex;align-items:center;justify-content:space-between;gap:20px;padding:19px 21px;border-bottom:1px solid #eceef2}
.staff-modal-heading h2{margin:0 0 4px;color:#172033;font-size:20px;font-weight:600}
.staff-modal-heading p{margin:0;color:#929aa8;font-size:13px}
.staff-modal-close{width:38px;height:38px;display:grid;place-items:center;padding:0;background:#fff;border:1px solid #e3e6eb;border-radius:9px;color:#687284;font-size:21px;cursor:pointer}
.staff-modal-close:hover{background:#fff3f4;color:#8d1f2d;border-color:#dab7bd}
.staff-modal-body{padding:20px 21px}
.staff-form-grid{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:14px}
.staff-form-group{display:flex;flex-direction:column;gap:6px}
.staff-form-group.full{grid-column:1/-1}
.staff-form-group label{color:#424c5e;font-size:13px;font-weight:600}
.staff-form-group input,.staff-form-group select{width:100%;min-height:44px;padding:10px 11px;background:#fff;border:1px solid #dfe3e9;border-radius:9px;color:#333d50;font:400 13px inherit;outline:none}
.form-note{margin-top:2px;color:#929aa8;font-size:11.5px;line-height:1.4}
.field-hidden{display:none!important}
.staff-modal-footer{display:flex;justify-content:flex-end;gap:8px;margin-top:19px;padding-top:17px;border-top:1px solid #eceef2}
.staff-modal-footer .staff-btn{min-height:38px;font-size:12.5px}

/* Balance */
.balance-staff-info{display:flex;justify-content:space-between;align-items:center;gap:15px;margin-bottom:16px;padding:13px 14px;background:linear-gradient(135deg,#fffafa,#fffdf7);border:1px solid #eadde0;border-radius:11px}
.balance-staff-info strong{display:block;margin-bottom:3px;color:#364052;font-size:14px;font-weight:600}
.balance-staff-info div{color:#748093;font-size:12px}
.balance-year{padding:6px 9px;background:#fff;border:1px solid #e3d9dc;border-radius:8px;color:#8d1f2d!important;font-size:12px!important;font-weight:600}
.shared-quota-card{margin-bottom:16px;padding:15px;background:linear-gradient(135deg,#fffaf3,#fffdf9);border:1px solid #eadbb5;border-radius:11px}
.shared-quota-header{display:flex;justify-content:space-between;align-items:flex-start;gap:15px;flex-wrap:wrap}
.shared-quota-title{display:block;margin-bottom:4px;color:#5f4916;font-size:14px;font-weight:600}
.shared-quota-subtitle{color:#8a7953;font-size:12px}
.shared-quota-badge{display:inline-flex;padding:6px 10px;background:#fff;border:1px solid #eadbb5;border-radius:999px;color:#85600f;font-size:11px;font-weight:500}
.shared-quota-grid{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:10px;margin-top:14px}
.shared-quota-item{min-height:82px;padding:11px;background:rgba(255,255,255,.7);border:1px solid #eee3ca;border-radius:9px}
.shared-quota-label{margin-bottom:7px;color:#8b7d5e;font-size:11px;font-weight:600;text-transform:uppercase;letter-spacing:.2px}
.shared-quota-item input{width:100%;min-height:40px;padding:8px 9px;border:1px solid #dfd4ba;border-radius:8px;font:400 13px inherit;outline:none}
.shared-used-value,.shared-remaining-value{font-size:18px;font-weight:600}
.shared-used-value{color:#8d1f2d}.shared-remaining-value{color:#20744b}
.balance-table-wrap{overflow-x:auto;border:1px solid #e7e9ef;border-radius:11px}
.balance-table{width:100%;min-width:650px;border-collapse:collapse}
.balance-table th{padding:12px;background:#f9fafc;border-bottom:1px solid #e7e9ef;color:#7b8698;font-size:11px;font-weight:600;text-align:left;text-transform:uppercase}
.balance-table td{padding:12px;border-bottom:1px solid #eef0f4;color:#566173;font-size:12.5px;vertical-align:middle}
.balance-table tbody tr:last-child td{border-bottom:0}
.balance-table input{width:95px;min-height:40px;padding:8px 9px;border:1px solid #dfe3e9;border-radius:8px;font:400 13px inherit;outline:none}
.balance-value{color:#8d1f2d;font-weight:600}.remaining-value{color:#20744b;font-weight:600}
.no-quota-badge{display:inline-flex;padding:6px 9px;background:#f2f3f6;border:1px solid #e1e4e9;border-radius:999px;color:#687284;font-size:11px;font-weight:500}
.balance-note{margin-top:13px;padding:11px 12px;background:#fafbfc;border:1px solid #e8ebef;border-radius:9px;color:#7b8494;font-size:12px;line-height:1.6}

@media(max-width:1000px){
  .staff-summary{grid-template-columns:repeat(2,minmax(0,1fr))}
  .staff-toolbar{align-items:stretch;flex-direction:column}
  .staff-toolbar-actions{width:100%;align-items:stretch;flex-direction:column}
  .staff-search{width:100%;max-width:none}
  .shared-quota-grid{grid-template-columns:repeat(2,minmax(0,1fr))}
}
@media(max-width:900px){
  .staff-table-wrap{overflow:visible}
  .staff-table{display:block;table-layout:auto}
  .staff-table thead{display:none}
  .staff-table tbody{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:10px;padding:10px}
  .staff-table tbody tr.staff-row{display:flex;flex-direction:column;min-width:0;padding:8px 11px;background:#fff;border:1px solid #e7eaf0;border-radius:10px;box-shadow:0 2px 8px rgba(31,41,61,.035)}
  .staff-table tbody tr.staff-row td{display:grid;grid-template-columns:minmax(100px,34%) minmax(0,1fr);gap:8px;width:100%!important;padding:7px 0;border-bottom:1px solid #f0f1f4;font-size:11.5px}
  .staff-table tbody tr.staff-row td:before{content:attr(data-label);color:#7b8698;font-size:10px;font-weight:600;line-height:1.4}
  .staff-table tbody tr.staff-row td:last-child{border:0}
  .staff-table tbody tr.staff-row td:nth-child(1){display:block}
  .staff-table tbody tr.staff-row td:nth-child(1):before{content:none}
  .staff-print-filters{width:100%;margin:0}
  .staff-print-filters select{flex:1;min-width:130px;max-width:none}
}
@media(max-width:650px){
  html body main .staff-page-header{position:relative;display:block!important;min-height:0;margin-bottom:18px;padding-top:52px}
  .staff-page-title{width:100%;max-width:100%;min-width:0}
  html body main .staff-page-header .pkb-auto-header-actions{position:absolute;top:0;right:0;width:auto!important;justify-content:flex-end!important;gap:8px!important;margin:0!important}
  html body main .staff-page-header .user-chip b{display:none!important}
  .staff-shell-header,.balance-staff-info{flex-direction:column;align-items:flex-start}
  .staff-page-title h1{font-size:24px}
  .staff-summary{grid-template-columns:repeat(2,minmax(0,1fr))}
  .staff-summary-card{min-height:90px;padding:12px}
  .staff-summary-card span{font-size:10px;line-height:1.35;overflow-wrap:anywhere}
  .staff-summary-card small{font-size:10.5px;line-height:1.35}
  .staff-form-grid,.temporary-credentials,.shared-quota-grid{grid-template-columns:1fr}
  .staff-form-group.full{grid-column:auto}
  .staff-header-actions{width:100%}
  .staff-header-actions .staff-btn{flex:1}
  .staff-print-filters{display:grid;grid-template-columns:1fr 1fr}
  .staff-print-filters select{width:100%;max-width:none;min-width:0}
  .staff-print-filters .staff-btn{grid-column:1/-1;width:100%}
  .staff-shell-header{width:100%;padding:14px}
  .staff-header-actions,.staff-print-filters{min-width:0}
  .staff-toolbar{padding:11px 14px}
  .staff-toolbar-actions{width:100%;min-width:0}
  .staff-toolbar-actions>.staff-btn{width:100%;flex:0 0 auto}
  .staff-search{width:100%;max-width:none}
  .staff-table tbody{grid-template-columns:1fr;gap:8px;padding:8px}
  .staff-table tbody tr.staff-row{padding:7px 10px}
  .staff-table tbody tr.staff-row td{grid-template-columns:minmax(76px,27%) minmax(0,1fr);gap:6px;padding:5px 0;font-size:10.5px}
  .staff-table tbody tr.staff-row td:before{font-size:9px;text-transform:uppercase}
  .staff-table tbody tr.staff-row td:nth-child(1){padding-bottom:8px}
  .staff-table .staff-btn{min-height:30px;padding:5px 6px;font-size:9.5px}
  .staff-actions{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:4px}
  .staff-actions form,.staff-actions .staff-btn{width:100%;min-width:0}
  .staff-approver-form{width:100%}
  .staff-approver-form select,.staff-approver-form input[type=date]{height:32px;font-size:10px}
  .department-admin-card{padding:10px;margin-bottom:12px}
  .department-admin-head{align-items:flex-start;flex-direction:column}
  .department-admin-head{gap:7px;margin-bottom:9px}
  .department-list{gap:6px;margin-top:9px}
  .department-add-form{gap:6px}
  .department-add-form input{min-height:35px;padding:6px 9px;font-size:12px}
  .department-add-form .staff-btn{min-height:34px;padding:7px 10px;font-size:11px}
  .department-row{display:flex;flex-wrap:wrap;align-items:stretch;gap:5px;padding:7px 8px}
  .department-edit-form,.department-delete-form{display:contents}
  .department-edit-form input[type=text]{flex:0 0 100%;width:100%;max-width:none;min-height:34px;padding:6px 9px;font-size:12px}
  .department-edit-form .staff-btn,.department-delete-form .staff-btn{flex:1 1 0;width:100%;min-width:0;min-height:34px;padding:7px 8px;font-size:11px}
  .permission-select-grid{grid-template-columns:1fr}
  .permission-role-card{padding:12px}
  .permission-selected{max-height:88px;overflow-y:auto;align-content:flex-start;padding-right:3px}
  .permission-chip{max-width:100%;font-size:10.5px}
  .permission-select-actions{align-items:stretch;flex-direction:column}
  .permission-select-actions .staff-btn{width:100%}
  .department-edit-form{width:100%}
  .department-edit-form input{width:100%;max-width:none}
  .department-add-form{width:100%}
  .department-add-form input{width:100%;min-width:0}
  .staff-modal-footer{flex-direction:column-reverse}
  .staff-modal-footer .staff-btn{width:100%}
}
@media(max-width:380px){
  .staff-summary{gap:8px}
  .staff-summary-card{min-height:84px;padding:10px}
  .staff-summary-card span{font-size:9px}
  .staff-summary-card strong{font-size:22px}
  .department-admin-head h2{font-size:16px}
  .department-edit-form .staff-btn,.department-delete-form .staff-btn{padding:8px 6px;font-size:11px}
  .staff-table tbody tr.staff-row td{grid-template-columns:minmax(70px,27%) minmax(0,1fr);gap:5px}
}
</style>
</head>

<body>

<div class="app">

    <%@ include file="includes/sidebar.jspf" %>

    <main>

        <div class="staff-management-page">

            <!-- =================================================
                 HEADER
                 ================================================= -->

            <div class="staff-page-header">

                <div class="staff-page-title">

                    <h1>Pengurusan Staf</h1>

                    <p>
                        Urus akaun pengguna, jawatan, jabatan, peranan dan kuota cuti staf.
                    </p>

                </div>

                <div class="pkb-auto-header-actions staff-page-top-actions">

                    <%@ include file="includes/notification-bell.jspf" %>

                    <div class="user-chip">

                    <div class="avatar">
                        <%= htmlEscape(
                            name.substring(0, 1).toUpperCase()
                        ) %>
                    </div>

                    <b>
                        <%= htmlEscape(name) %>
                    </b>

                    </div>

                </div>

            </div>

            <!-- =================================================
                 ERROR
                 ================================================= -->

            <% if (error != null) { %>

                <div class="staff-alert error">

                    <%
                        if ("invalid".equals(error)) {

                            out.print(
                                "Sila lengkapkan semua maklumat yang diperlukan."
                            );

                        } else if ("invalidAction".equals(error)) {

                            out.print(
                                "Tindakan yang dipilih tidak sah."
                            );

                        } else if ("invalidRole".equals(error)) {

                            out.print(
                                "Jenis pengguna yang dipilih tidak sah."
                            );

                        } else if ("departmentRequired".equals(error)) {

                            out.print(
                                "Jabatan diperlukan untuk Staf dan Ketua Unit."
                            );

                        } else if ("invalidDepartment".equals(error)) {
                            out.print("Jabatan tidak sah. Pilih jabatan daripada senarai yang telah didaftarkan.");

                        } else if ("invalidAppointmentDate".equals(error)) {
                            out.print("Tarikh lantikan tidak sah.");

                        } else if ("invalidDepartmentName".equals(error)) {
                            out.print("Nama jabatan diperlukan dan mestilah tidak melebihi 100 aksara.");

                        } else if ("duplicateDepartment".equals(error)) {
                            out.print("Nama jabatan tersebut telah wujud.");

                        } else if ("departmentInUse".equals(error)) {
                            out.print("Jabatan ini masih digunakan. Tukar jabatan staf berkaitan sebelum memadamnya.");

                        } else if ("departmentNotFound".equals(error)) {
                            out.print("Jabatan tidak ditemui.");

                        } else if ("invalidHod".equals(error)) {

                            out.print(
                                "Ketua Unit yang dipilih bukan daripada jabatan yang sama."
                            );

                        } else if ("invalidApprover".equals(error)) {

                            out.print(
                                "Pegawai semakan cuti mestilah Ketua Unit daripada jabatan staf yang sama."
                            );

                        } else if ("invalidBackupApprover".equals(error)) {

                            out.print(
                                "Pilih pegawai semakan utama dan sandaran yang berbeza daripada jabatan staf yang sama."
                            );

                        } else if ("emailExists".equals(error)) {

                            out.print(
                                "Alamat e-mel ini telah didaftarkan."
                            );

                        } else if ("selfRole".equals(error)) {

                            out.print(
                                "Anda tidak boleh menukar peranan Pentadbir Sistem bagi akaun anda sendiri."
                            );

                        } else if ("selfDelete".equals(error)) {

                            out.print(
                                "Anda tidak boleh memadam akaun anda sendiri."
                            );

                        } else if ("selfHod".equals(error)) {

                            out.print(
                                "Pengguna tidak boleh ditetapkan sebagai Ketua Unit kepada dirinya sendiri."
                            );

                        } else if ("notFound".equals(error)) {

                            out.print(
                                "Rekod pengguna tidak ditemui."
                            );

                        } else if ("cannotDeleteHR".equals(error)) {

                            out.print(
                                "Akaun Pentadbir Sistem tidak boleh dipadam."
                            );

                        } else if ("deleteReferenced".equals(error)) {

                            out.print(
                                "Akaun ini tidak boleh dipadam kerana mempunyai rekod sistem yang berkaitan."
                            );

                        } else if ("pendingApprovals".equals(error)) {
                            out.print("Akaun ini masih mempunyai permohonan cuti menunggu kelulusan. Selesaikan atau pindahkan kelulusan tersebut dahulu.");

                        } else if ("invalidEmail".equals(error)) {

                            out.print(
                                "Alamat e-mel yang dimasukkan tidak sah."
                            );

                        } else if ("nameLength".equals(error)) {

                            out.print(
                                "Nama yang dimasukkan terlalu panjang."
                            );

                        } else if ("positionLength".equals(error)) {

                            out.print(
                                "Jawatan yang dimasukkan terlalu panjang."
                            );

                        } else if ("invalidBalance".equals(error)) {

                            out.print(
                                "Maklumat kuota cuti tidak sah. Pastikan semua nilai menggunakan nombor bulat."
                            );

                        } else if ("quotaBelowUsed".equals(error)) {

                            out.print(
                                "Kuota baharu tidak boleh lebih rendah daripada jumlah cuti yang telah digunakan."
                            );

                        } else if ("sharedBalanceMissing".equals(error)) {

                            out.print(
                                "Rekod Cuti Tahunan atau Cuti Kecemasan tidak lengkap."
                            );

                        } else if ("balanceNotFound".equals(error)) {

                            out.print(
                                "Maklumat staf atau jenis cuti tidak ditemui."
                            );

                        } else {

                            out.print(
                                "Tindakan pengurusan staf tidak berjaya."
                            );
                        }
                    %>

                </div>

            <% } %>

            <!-- =================================================
                 SUCCESS
                 ================================================= -->

            <%
                if (
                    success != null &&
                    temporaryPassword == null
                ) {
            %>

                <div class="staff-alert success">

                    <%
                        if ("added".equals(success)) {

                            out.print(
                                "Akaun pengguna berjaya dicipta."
                            );

                        } else if ("edited".equals(success)) {

                            out.print(
                                "Maklumat pengguna berjaya dikemas kini."
                            );

                        } else if ("deleted".equals(success)) {

                            out.print(
                                "Akaun dinyahaktifkan. Sejarah dan rekod terdahulu dikekalkan."
                            );

                        } else if ("restored".equals(success)) {
                            out.print("Akaun berjaya diaktifkan semula.");

                        } else if ("balanceUpdated".equals(success)) {

                            out.print(
                                "Kuota cuti staf berjaya dikemas kini."
                            );

                        } else if ("approverUpdated".equals(success)) {

                            out.print(
                                "Pegawai semakan cuti utama dan sandaran berjaya dikemas kini."
                            );

                        } else if ("permissionsUpdated".equals(success)) {
                            out.print("Kelayakan Ketua Unit dan Pegawai Semakan Cuti berjaya dikemas kini.");

                        } else if ("appointmentDateUpdated".equals(success)) {
                            out.print("Tarikh lantikan berjaya dikemas kini.");

                        } else if ("departmentUpdated".equals(success)) {
                            out.print("Maklumat jabatan berjaya dikemas kini.");

                        } else if ("departmentDeleted".equals(success)) {
                            out.print("Jabatan berjaya dipadam.");

                        } else {

                            out.print(
                                "Maklumat berjaya dikemas kini."
                            );
                        }
                    %>

                </div>

            <% } %>

            <!-- =================================================
                 TEMP PASSWORD
                 ================================================= -->

            <% if (temporaryPassword != null) { %>

                <div class="temporary-password-card">

                    <h3>
                        <%= temporaryPasswordReset
                            ? "Kata Laluan Sementara Berjaya Ditetapkan Semula"
                            : "Akaun Pengguna Berjaya Dicipta" %>
                    </h3>

                    <p>
                        <%= temporaryPasswordReset
                            ? "Berikan kata laluan sementara baharu berikut kepada pengguna. Kata laluan lama telah dibatalkan."
                            : "Berikan maklumat log masuk sementara berikut kepada pengguna baharu." %>
                    </p>

                    <div class="temporary-credentials">

                        <div class="temporary-credential">

                            <span>E-mel</span>

                            <strong>
                                <%= htmlEscape(temporaryEmail) %>
                            </strong>

                        </div>

                        <div class="temporary-credential">

                            <span>
                                Kata Laluan Sementara
                            </span>

                            <strong class="temp-password">
                                <span id="temporaryPasswordValue">
                                <%= htmlEscape(temporaryPassword) %>
                                </span>
                            </strong>

                            <button
                                type="button"
                                class="staff-btn secondary"
                                style="margin-top:8px"
                                onclick="copyTemporaryPassword()"
                            >
                                Salin Kata Laluan
                            </button>
                            <span id="temporaryPasswordCopyStatus" aria-live="polite"></span>

                        </div>

                    </div>

                    <p>
                        Pengguna perlu menukar kata laluan semasa log masuk seterusnya.
                    </p>

                    <form
                        method="post"
                        action="<%= request.getContextPath() %>/staff"
                    >

                        <input
                            type="hidden"
                            name="action"
                            value="clearTemp"
                        >

                        <button
                            type="submit"
                            class="staff-btn secondary"
                        >
                            Sembunyikan Maklumat
                        </button>

                    </form>

                </div>

            <% } %>

            <!-- =================================================
                 SUMMARY
                 ================================================= -->

            <div class="staff-summary">

                <div class="staff-summary-card">

                    <span>
                        Jumlah Pengguna
                    </span>

                    <strong>
                        <%= totalUsers %>
                    </strong>

                    <small>
                        Akaun dalam sistem
                    </small>

                </div>

                <div class="staff-summary-card">

                    <span>
                        Staf
                    </span>

                    <strong>
                        <%= staffCount %>
                    </strong>

                    <small>
                        Pengguna biasa
                    </small>

                </div>

                <div class="staff-summary-card">

                    <span>
                        Pegawai semakan cuti
                    </span>

                    <strong>
                        <%= hodCount %>
                    </strong>

                    <small>
                        Ditugaskan kepada staf mengikut jabatan
                    </small>

                </div>

                <div class="staff-summary-card">

                    <span>
                        Pengurusan
                    </span>

                    <strong>
                        <%= managementCount %>
                    </strong>

                    <small>
                        Pegawai kelulusan
                    </small>

                </div>

            </div>

            <!-- Department catalogue management -->
            <section class="department-admin-card">
                <div class="department-admin-head">
                    <div>
                        <h2>Pengurusan Jabatan</h2>
                        <p>Tambah, kemas kini atau padam jabatan. Jabatan yang masih digunakan perlu ditukar bagi staf dahulu sebelum dipadam.</p>
                    </div>
                    <form method="post" action="<%= request.getContextPath() %>/staff" class="department-add-form">
                        <input type="hidden" name="action" value="addDepartment">
                        <input type="text" name="departmentName" maxlength="100" placeholder="Nama jabatan baharu" required>
                        <button type="submit" class="staff-btn primary">Tambah Jabatan</button>
                    </form>
                </div>
                <div class="department-list">
                    <% if (departments != null) { for (java.util.Map<String, Object> d : departments) { %>
                        <div class="department-row">
                            <form method="post" action="<%= request.getContextPath() %>/staff" class="department-edit-form">
                                <input type="hidden" name="action" value="updateDepartment">
                                <input type="hidden" name="departmentId" value="<%= htmlEscape(d.get("id")) %>">
                                <input type="text" name="departmentName" maxlength="100" value="<%= htmlEscape(d.get("name")) %>" required>
                                <button type="submit" class="staff-btn secondary">Simpan Nama</button>
                            </form>
                            <form method="post" action="<%= request.getContextPath() %>/staff" class="department-delete-form" onsubmit="return confirm('Padam jabatan ini?');">
                                <input type="hidden" name="action" value="deleteDepartment">
                                <input type="hidden" name="departmentId" value="<%= htmlEscape(d.get("id")) %>">
                                <button type="submit" class="staff-btn danger">Padam</button>
                            </form>
                        </div>
                    <% } } %>
                </div>
            </section>

            <section class="department-admin-card staff-permissions-card">
                <div class="department-admin-head">
                    <div>
                        <h2>Kelayakan Ketua Unit &amp; Pegawai Semakan Cuti</h2>
                        <p>Pilih staf yang diberi setiap peranan. Pegawai Semakan Cuti yang layak juga boleh dipilih sebagai pegawai sandaran.</p>
                    </div>
                </div>
                <form method="post" action="<%= request.getContextPath() %>/staff">
                    <input type="hidden" name="action" value="updateRoleEligibility">
                    <div class="permission-select-grid">
                        <div class="permission-role-card" data-permission-picker data-input-name="unitHeadIds" data-eligibility="canBeUnitHead">
                            <div class="permission-role-head"><span>Ketua Unit</span></div>
                            <div class="permission-picker">
                                <input type="search" placeholder="Cari nama atau jabatan…" aria-label="Cari staf untuk Ketua Unit" autocomplete="off">
                                <div class="permission-suggestions" role="listbox"></div>
                            </div>
                            <div class="permission-selected" aria-live="polite"></div>
                        </div>
                        <div class="permission-role-card" data-permission-picker data-input-name="leaveApproverIds" data-eligibility="canBeLeaveApprover">
                            <div class="permission-role-head"><span>Pegawai Semakan Cuti</span></div>
                            <div class="permission-picker">
                                <input type="search" placeholder="Cari nama atau jabatan…" aria-label="Cari staf untuk Pegawai Semakan Cuti" autocomplete="off">
                                <div class="permission-suggestions" role="listbox"></div>
                            </div>
                            <div class="permission-selected" aria-live="polite"></div>
                        </div>
                    </div>
                    <div class="permission-select-actions"><span class="department-admin-note">Cari dan tambah staf; pilih × pada nama untuk membuangnya.</span><button type="submit" class="staff-btn secondary">Simpan Kelayakan</button></div>
                    <div class="permission-staff-data" hidden>
                        <% if (staff != null) { for (java.util.Map<String, Object> permissionUser : staff) {
                            if (!Boolean.TRUE.equals(permissionUser.get("isActive"))) continue;
                            String permissionRole = String.valueOf(permissionUser.get("role"));
                            if ("HOD".equals(permissionRole)) permissionRole = "STAFF";
                            String permissionLabel = String.valueOf(permissionUser.get("name")) + (permissionUser.get("department") == null ? "" : " · " + permissionUser.get("department"));
                        %>
                            <span data-staff-option data-id="<%= htmlEscape(permissionUser.get("id")) %>" data-label="<%= htmlEscape(permissionLabel) %>" data-name="<%= htmlEscape(permissionUser.get("name")) %>" data-can-be-unit-head="<%= Boolean.TRUE.equals(permissionUser.get("canBeUnitHead")) %>" data-can-be-leave-approver="<%= Boolean.TRUE.equals(permissionUser.get("canBeLeaveApprover")) %>"></span>
                        <% } } %>
                    </div>
                </form>
            </section>

            <!-- =================================================
                 STAFF CARD
                 ================================================= -->

            <div class="staff-shell">

                <div class="staff-shell-header">

                    <div class="staff-shell-title">

                        <h2>
                            Senarai Pengguna
                        </h2>

                        <p>
                            Maklumat pengguna dan tindakan pentadbiran staf.
                        </p>

                    </div>

                    <div class="staff-header-actions">

                        <form class="staff-print-filters" method="get" action="<%= request.getContextPath() %>/print-staff-list" target="_blank">
                            <select id="staffDepartmentFilter" name="department" aria-label="Tapis jabatan">
                                <option value="">Semua jabatan</option>
                                <% if (departments != null) { for (java.util.Map<String, Object> d : departments) { %>
                                    <option value="<%= htmlEscape(d.get("name")) %>"><%= htmlEscape(d.get("name")) %></option>
                                <% } } %>
                            </select>
                            <select id="staffRoleFilter" name="role" aria-label="Tapis peranan">
                                <option value="">Semua peranan</option>
                                <option value="STAFF">Staf</option>
                                <option value="MANAGEMENT">Pengurusan</option>
                                <option value="HR">Pentadbir Sistem</option>
                            </select>
                            <select id="staffStatusFilter" name="active" aria-label="Tapis status akaun">
                                <option value="1" selected>Akaun aktif</option>
                                <option value="0">Akaun tidak aktif</option>
                                <option value="">Semua status</option>
                            </select>
                            <select id="staffSortFilter" name="sort" aria-label="Susun senarai">
                                <option value="name">Susun: Nama</option>
                                <option value="department">Susun: Jabatan</option>
                                <option value="role">Susun: Peranan</option>
                                <option value="appointment">Susun: Tarikh lantikan</option>
                            </select>
                            <button type="submit" class="staff-btn print">Cetak Senarai</button>
                        </form>

                    </div>

                </div>

                <div class="staff-toolbar">

                    <div class="staff-count">

                        Memaparkan

                        <strong id="visibleStaffCount">
                            <%= totalUsers %>
                        </strong>

                        pengguna

                    </div>

                    <div class="staff-toolbar-actions">

                    <button type="button" class="staff-btn primary" onclick="openAddModal()">
                        ＋ Tambah Pengguna
                    </button>

                    <div class="staff-search">

                        <span>⌕</span>

                        <input
                            type="text"
                            id="staffSearch"
                            placeholder="Cari nama, jawatan, e-mel, peranan atau jabatan..."
                        >

                    </div>

                    </div>

                </div>

                <!-- =================================================
                     MAIN TABLE
                     ================================================= -->

                <div class="staff-table-wrap">

                    <table
                        class="staff-table"
                        id="staffTable"
                    >

                        <thead>

                            <tr>
                                <th>Nama / E-mel</th>
                                <th>Jawatan</th>
                                <th>Tarikh Lantikan</th>
                                <th>Jenis Pengguna</th>
                                <th>Jabatan</th>
                                <th>Sokongan Ketua Unit (Pilihan)</th>
                                <th>Pegawai Semakan Cuti</th>
                                <th>Kuota Cuti</th>
                                <th>Tindakan</th>
                            </tr>

                        </thead>

                        <tbody>

                        <%
                            if (
                                staff != null &&
                                !staff.isEmpty()
                            ) {

                                for (
                                    java.util.Map<String, Object> r :
                                    staff
                                ) {

                                    String staffRole =
                                        r.get("role") == null
                                            ? ""
                                            : String.valueOf(
                                                r.get("role")
                                            );
                                    if ("HOD".equals(staffRole)) staffRole = "STAFF";

                                    String department =
                                        r.get("department") == null
                                            ? ""
                                            : String.valueOf(
                                                r.get("department")
                                            );

                                    String hodName =
                                        r.get("hodName") == null
                                            ? ""
                                            : String.valueOf(
                                                r.get("hodName")
                                            );

                                    String position =
                                        r.get("position") == null
                                            ? ""
                                            : String.valueOf(
                                                r.get("position")
                                            );

                                    Object hodId =
                                        r.get("hodId");
                                    Object leaveApproverId = r.get("leaveApproverId");
                                    Object backupLeaveApproverId = r.get("backupLeaveApproverId");
                                    Object appointmentDate = r.get("appointmentDate");
                                    String appointmentDateValue = appointmentDate == null ? "" : String.valueOf(appointmentDate);
                                    boolean isActive = Boolean.TRUE.equals(r.get("isActive"));
                        %>

                            <tr class="staff-row"
                                data-name="<%= htmlEscape(r.get("name")) %>"
                                data-role="<%= htmlEscape(staffRole) %>"
                                data-department="<%= htmlEscape(department) %>"
                                data-active="<%= isActive ? "1" : "0" %>"
                                data-appointment="<%= htmlEscape(appointmentDateValue) %>">

                                <td data-label="Nama / E-mel">

                                    <div class="staff-name">

                                        <strong>
                                            <%= htmlEscape(
                                                r.get("name")
                                            ) %>
                                        </strong>

                                        <span class="staff-email">
                                            <%= htmlEscape(r.get("email")) %>
                                        </span>
                                        <% if (!isActive) { %>
                                            <small class="inactive-account-label">Akaun tidak aktif</small>
                                        <% } %>

                                    </div>

                                </td>

                                <td data-label="Jawatan">

                                    <% if (!position.isBlank()) { %>

                                        <span class="position-text">
                                            <%= htmlEscape(position) %>
                                        </span>

                                    <% } else { %>

                                        —

                                    <% } %>

                                </td>

                                <td data-label="Tarikh Lantikan">
                                    <% if (isActive) { %>
                                    <form method="post" action="<%= request.getContextPath() %>/staff" class="staff-approver-form">
                                        <input type="hidden" name="action" value="setAppointmentDate">
                                        <input type="hidden" name="id" value="<%= htmlEscape(r.get("id")) %>">
                                        <input type="date" name="appointmentDate" value="<%= htmlEscape(appointmentDateValue) %>" aria-label="Tarikh lantikan <%= htmlEscape(r.get("name")) %>">
                                        <button type="submit" class="staff-btn secondary">Simpan</button>
                                        <small>Tarikh: <%= appointmentDate == null ? "Belum ditetapkan" : new java.text.SimpleDateFormat("dd/MM/yyyy").format(appointmentDate) %></small>
                                    </form>
                                    <% } else { %>
                                        <%= appointmentDate == null ? "Belum ditetapkan" : new java.text.SimpleDateFormat("dd/MM/yyyy").format(appointmentDate) %>
                                    <% } %>
                                </td>

                                <td data-label="Jenis Pengguna">

                                    <span
                                        class="staff-role-badge <%= htmlEscape(staffRole) %>"
                                    >
                                        <%= htmlEscape(
                                            roleName(staffRole)
                                        ) %>
                                    </span>

                                </td>

                                <td data-label="Jabatan">

                                    <% if (!department.isBlank()) { %>

                                        <span class="department-badge">
                                            <%= htmlEscape(
                                                departmentName(
                                                    department
                                                )
                                            ) %>
                                        </span>

                                    <% } else { %>

                                        —

                                    <% } %>

                                </td>

                                <td data-label="Sokongan Ketua Unit">
                                    <% if ("STAFF".equals(staffRole) && isActive) { %>
                                        <form method="post" action="<%= request.getContextPath() %>/staff" class="staff-approver-form">
                                            <input type="hidden" name="action" value="setUnitHead">
                                            <input type="hidden" name="id" value="<%= htmlEscape(r.get("id")) %>">
                                            <label>Sokongan Ketua Unit (pilihan)</label>
                                            <select name="unitHeadId" aria-label="Ketua Unit sokongan untuk <%= htmlEscape(r.get("name")) %>">
                                                <option value="">Tiada Ketua Unit</option>
                                                <% if (hods != null) { for (java.util.Map<String, Object> hod : hods) {
                                                    String candidateDept = hod.get("department") == null ? "" : String.valueOf(hod.get("department"));
                                                    String candidateRole = String.valueOf(hod.get("role"));
                                                    String optionId = String.valueOf(hod.get("id"));
                                                    if (Boolean.TRUE.equals(hod.get("canBeUnitHead")) && department.equals(candidateDept)
                                                            && !String.valueOf(r.get("id")).equals(optionId)) {
                                                %>
                                                    <option value="<%= htmlEscape(optionId) %>" <%= hodId != null && optionId.equals(String.valueOf(hodId)) ? "selected" : "" %>>
                                                        <%= htmlEscape(hod.get("name")) %> · Ketua Unit
                                                    </option>
                                                <% } } } %>
                                            </select>
                                            <button type="submit" class="staff-btn secondary">Simpan</button>
                                        </form>
                                    <% } else { %>
                                        —
                                    <% } %>
                                </td>

                                <td data-label="Pegawai Semakan Cuti">
                                    <% if (isActive && ("STAFF".equals(staffRole) || "HOD".equals(staffRole) || "MANAGEMENT".equals(staffRole) || "HR".equals(staffRole))) { %>
                                        <form method="post" action="<%= request.getContextPath() %>/staff" class="staff-approver-form">
                                            <input type="hidden" name="action" value="setApprover">
                                            <input type="hidden" name="id" value="<%= htmlEscape(r.get("id")) %>">
                                            <label>Utama</label>
                                            <select name="approverId" aria-label="Pegawai semakan cuti utama untuk <%= htmlEscape(r.get("name")) %>" required>
                                                <option value="">Pilih pegawai</option>
                                                <% if (hods != null) { for (java.util.Map<String, Object> hod : hods) {
                                                    String hodDepartment = hod.get("department") == null ? "" : String.valueOf(hod.get("department"));
                                                    String hodRole = String.valueOf(hod.get("role"));
                                                    boolean eligible = Boolean.TRUE.equals(hod.get("canBeLeaveApprover"));
                                                    if (eligible && !String.valueOf(r.get("id")).equals(String.valueOf(hod.get("id")))) {
                                                        String optionId = String.valueOf(hod.get("id"));
                                                %>
                                                    <option value="<%= htmlEscape(optionId) %>" <%= leaveApproverId != null && optionId.equals(String.valueOf(leaveApproverId)) ? "selected" : "" %>>
                                                        <%= htmlEscape(hod.get("name")) %> · <%= "MANAGEMENT".equals(hodRole) ? "Pengurusan" : "STAFF".equals(hodRole) || "HOD".equals(hodRole) ? "Staf" : "Pentadbir Sistem" %>
                                                    </option>
                                                <% } } } %>
                                            </select>
                                            <label>Sandaran (pilihan)</label>
                                            <select name="backupApproverId" aria-label="Pegawai semakan cuti sandaran untuk <%= htmlEscape(r.get("name")) %>">
                                                <option value="">Tiada pegawai sandaran</option>
                                                <% if (hods != null) { for (java.util.Map<String, Object> hod : hods) {
                                                    String hodDepartment = hod.get("department") == null ? "" : String.valueOf(hod.get("department"));
                                                    String hodRole = String.valueOf(hod.get("role"));
                                                    boolean eligible = Boolean.TRUE.equals(hod.get("canBeLeaveApprover"));
                                                    if (eligible && !String.valueOf(r.get("id")).equals(String.valueOf(hod.get("id")))) {
                                                        String optionId = String.valueOf(hod.get("id"));
                                                %>
                                                    <option value="<%= htmlEscape(optionId) %>" <%= backupLeaveApproverId != null && optionId.equals(String.valueOf(backupLeaveApproverId)) ? "selected" : "" %>>
                                                        <%= htmlEscape(hod.get("name")) %> · <%= "MANAGEMENT".equals(hodRole) ? "Pengurusan" : "STAFF".equals(hodRole) || "HOD".equals(hodRole) ? "Staf" : "Pentadbir Sistem" %>
                                                    </option>
                                                <% } } } %>
                                            </select>
                                            <button type="submit" class="staff-btn secondary">Simpan</button>
                                        </form>
                                    <% } else { %>
                                        <%= r.get("leaveApproverName") == null ? "—" : htmlEscape(r.get("leaveApproverName")) %><br>
                                        <small>Sandaran: <%= r.get("backupLeaveApproverName") == null ? "—" : htmlEscape(r.get("backupLeaveApproverName")) %></small>
                                    <% } %>
                                </td>

                                <td data-label="Kuota Cuti">
                                    <% if (isActive) { %>
                                    <button
                                        type="button"
                                        class="staff-btn gold"
                                        onclick="openBalanceModal('<%= r.get("id") %>')"
                                    >
                                        Urus Kuota Cuti
                                    </button>
                                    <% } else { %>—<% } %>

                                </td>

                                <td data-label="Tindakan">

                                    <div class="staff-actions <%= "HR".equals(staffRole) ? "staff-actions-admin" : "" %>">

                                        <% if (isActive) { %>
                                        <button
                                            type="button"
                                            class="staff-btn secondary edit-staff-button"

                                            data-id="<%= htmlEscape(r.get("id")) %>"

                                            data-name="<%= htmlEscape(r.get("name")) %>"

                                            data-position="<%= htmlEscape(position) %>"

                                            data-email="<%= htmlEscape(r.get("email")) %>"

                                            data-role="<%= htmlEscape(staffRole) %>"

                                            data-department="<%= htmlEscape(department) %>"

                                            data-hod-id="<%= hodId == null
                                                ? ""
                                                : htmlEscape(hodId)
                                            %>"

                                            onclick="openEditModal(this)"
                                        >
                                            Kemaskini
                                        </button>
                                        <% } %>

                                        <%
                                            if (
                                                isActive &&
                                                ("STAFF".equals(staffRole)
                                                || "HOD".equals(staffRole)
                                                || "MANAGEMENT".equals(staffRole))
                                            ) {
                                        %>

                                            <form
                                                method="post"
                                                action="<%= request.getContextPath() %>/staff"
                                                onsubmit="return confirm('Tetapkan kata laluan sementara baharu untuk pengguna ini? Kata laluan lama akan dibatalkan serta-merta.');"
                                            >

                                                <input type="hidden" name="action" value="resetPassword">
                                                <input type="hidden" name="id" value="<%= htmlEscape(r.get("id")) %>">

                                                <button type="submit" class="staff-btn secondary">
                                                    Reset Kata Laluan
                                                </button>

                                            </form>

                                            <form
                                                method="post"
                                                action="<%= request.getContextPath() %>/staff"
                                                onsubmit="return confirm('Nyahaktifkan akaun ini? Akses log masuk akan dihentikan, tetapi sejarah permohonan dan rekod sistem akan dikekalkan.');"
                                            >

                                                <input
                                                    type="hidden"
                                                    name="action"
                                                    value="delete"
                                                >

                                                <input
                                                    type="hidden"
                                                    name="id"
                                                    value="<%= htmlEscape(
                                                        r.get("id")
                                                    ) %>"
                                                >

                                                <button
                                                    type="submit"
                                                    class="staff-btn danger"
                                                >
                                                    Nyahaktifkan
                                                </button>

                                            </form>

                                        <% } else if (!isActive) { %>
                                            <form method="post" action="<%= request.getContextPath() %>/staff"
                                                  onsubmit="return confirm('Aktifkan semula akaun ini?');">
                                                <input type="hidden" name="action" value="restore">
                                                <input type="hidden" name="id" value="<%= htmlEscape(r.get("id")) %>">
                                                <button type="submit" class="staff-btn secondary">Aktifkan Semula</button>
                                            </form>
                                        <% } %>

                                    </div>

                                </td>

                            </tr>

                        <%
                                }

                            } else {
                        %>

                            <tr>

                                <td
                                    colspan="9"
                                    class="staff-empty"
                                >

                                    <div class="staff-empty-icon">
                                        ◉
                                    </div>

                                    <strong>
                                        Tiada Rekod Pengguna
                                    </strong>

                                    <p>
                                        Belum ada pengguna direkodkan dalam sistem.
                                    </p>

                                </td>

                            </tr>

                        <% } %>

                        </tbody>

                    </table>

                </div>

                <div
                    class="staff-no-search"
                    id="staffNoSearch"
                >
                    Tiada pengguna sepadan dengan penapis atau carian anda.
                </div>

            </div>            <!-- =================================================
                 QUOTA MODALS
                 ================================================= -->

            <%
                if (
                    staff != null &&
                    !staff.isEmpty()
                ) {

                    for (
                        java.util.Map<String, Object> r :
                        staff
                    ) {

                        String balanceDepartment =
                            r.get("department") == null
                                ? ""
                                : String.valueOf(
                                    r.get("department")
                                );

                        String balancePosition =
                            r.get("position") == null
                                ? ""
                                : String.valueOf(
                                    r.get("position")
                                );

                        @SuppressWarnings("unchecked")
                        java.util.List<java.util.Map<String, Object>> balances =
                            (java.util.List<java.util.Map<String, Object>>)
                            r.get("balances");

                        // =========================================
                        // FIND ANNUAL + EMERGENCY
                        // =========================================

                        Integer annualTypeId = null;
                        Integer emergencyTypeId = null;

                        java.util.Map<String, Object> annualBalance =
                            null;

                        java.util.Map<String, Object> emergencyBalance =
                            null;

                        if (leaveTypes != null) {

                            for (
                                java.util.Map<String, Object> lt :
                                leaveTypes
                            ) {

                                Object typeIdObject =
                                    lt.get("id");

                                if (
                                    !(typeIdObject instanceof Number)
                                ) {
                                    continue;
                                }

                                int typeId =
                                    ((Number) typeIdObject)
                                        .intValue();

                                String leaveName =
                                    lt.get("name") == null
                                        ? ""
                                        : String.valueOf(
                                            lt.get("name")
                                        ).trim();

                                if (
                                    "Cuti Tahunan".equalsIgnoreCase(
                                        leaveName
                                    )
                                ) {

                                    annualTypeId =
                                        typeId;

                                    annualBalance =
                                        findBalance(
                                            balances,
                                            typeId
                                        );

                                } else if (
                                    "Cuti Kecemasan".equalsIgnoreCase(
                                        leaveName
                                    )
                                ) {

                                    emergencyTypeId =
                                        typeId;

                                    emergencyBalance =
                                        findBalance(
                                            balances,
                                            typeId
                                        );
                                }
                            }
                        }

                        // =========================================
                        // SHARED ENTITLEMENT
                        // =========================================

                        int annualEntitlement =
                            annualBalance == null ||
                            annualBalance.get("entitlement") == null
                                ? 0
                                : ((Number)
                                    annualBalance.get("entitlement")
                                  ).intValue();

                        int emergencyEntitlement =
                            emergencyBalance == null ||
                            emergencyBalance.get("entitlement") == null
                                ? 0
                                : ((Number)
                                    emergencyBalance.get("entitlement")
                                  ).intValue();

                        int sharedEntitlement =
                            Math.max(
                                annualEntitlement,
                                emergencyEntitlement
                            );

                        // =========================================
                        // SHARED USED
                        // =========================================

                        int annualUsed =
                            annualBalance == null ||
                            annualBalance.get("usedDays") == null
                                ? 0
                                : ((Number)
                                    annualBalance.get("usedDays")
                                  ).intValue();

                        int emergencyUsed =
                            emergencyBalance == null ||
                            emergencyBalance.get("usedDays") == null
                                ? 0
                                : ((Number)
                                    emergencyBalance.get("usedDays")
                                  ).intValue();

                        int sharedUsed =
                            annualUsed
                            +
                            emergencyUsed;

                        int carryForwardDays =
                            annualBalance == null || annualBalance.get("carryForwardDays") == null
                                ? 0
                                : ((Number) annualBalance.get("carryForwardDays")).intValue();

                        int carryForwardUsed =
                            annualBalance == null || annualBalance.get("carryForwardUsed") == null
                                ? 0
                                : ((Number) annualBalance.get("carryForwardUsed")).intValue();

                        int currentYearUsed = Math.max(0, sharedUsed - carryForwardUsed);

                        int sharedRemaining =
                            Math.max(0, carryForwardDays - carryForwardUsed)
                            + Math.max(0, sharedEntitlement - currentYearUsed);
            %>

                <!-- =================================================
                     BALANCE MODAL
                     ================================================= -->

                <div
                    id="balanceBox-<%= r.get("id") %>"
                    class="staff-modal"
                >

                    <div class="staff-modal-box balance-modal-box">

                        <!-- =========================================
                             HEADER
                             ========================================= -->

                        <div class="staff-modal-header">

                            <div class="staff-modal-heading">

                                <h2>
                                    Urus Kuota Cuti
                                </h2>

                                <p>
                                    Laraskan kelayakan cuti staf tanpa mengubah penggunaan cuti.
                                </p>

                            </div>

                            <button
                                type="button"
                                class="staff-modal-close"
                                onclick="closeBalanceModal('<%= r.get("id") %>')"
                            >
                                &times;
                            </button>

                        </div>

                        <!-- =========================================
                             BODY
                             ========================================= -->

                        <div class="staff-modal-body">

                            <!-- =====================================
                                 STAFF INFORMATION
                                 ===================================== -->

                            <div class="balance-staff-info">

                                <div>

                                    <strong>
                                        <%= htmlEscape(
                                            r.get("name")
                                        ) %>
                                    </strong>

                                    <div>
                                        <%= balancePosition.isBlank()
                                            ? "Jawatan tidak dinyatakan"
                                            : htmlEscape(
                                                balancePosition
                                            )
                                        %>
                                    </div>

                                    <div>
                                        <%= balanceDepartment.isBlank()
                                            ? "Tiada jabatan"
                                            : htmlEscape(
                                                departmentName(
                                                    balanceDepartment
                                                )
                                            )
                                        %>
                                    </div>

                                </div>

                                <div class="balance-year">

                                    Tahun Cuti:

                                    <strong>
                                        <%= currentYear %>
                                    </strong>

                                </div>

                            </div>

                            <!-- =====================================
                                 QUOTA FORM
                                 ===================================== -->

                            <form
                                method="post"
                                action="<%= request.getContextPath() %>/leave-balance"
                                class="quota-form"
                            >

                                <input
                                    type="hidden"
                                    name="userId"
                                    value="<%= r.get("id") %>"
                                >

                                <input
                                    type="hidden"
                                    name="leaveYear"
                                    value="<%= currentYear %>"
                                >

                                <!-- =================================
                                     SHARED ANNUAL + EMERGENCY
                                     ================================= -->

                                <div class="shared-quota-card">

                                    <div class="shared-quota-header">

                                        <div>

                                            <strong class="shared-quota-title">
                                                Cuti Tahunan + Cuti Kecemasan
                                            </strong>

                                            <span class="shared-quota-subtitle">
                                                Kedua-dua jenis cuti berkongsi satu kuota yang sama.
                                            </span>

                                        </div>

                                        <span class="shared-quota-badge">
                                            KUOTA BERSAMA
                                        </span>

                                    </div>

                                    <div class="shared-quota-grid">

                                        <!-- KUOTA -->

                                        <div class="shared-quota-item">

                                            <div class="shared-quota-label">
                                                Kuota
                                            </div>

                                            <input
                                                type="number"
                                                name="sharedEntitlement"
                                                min="<%= sharedUsed %>"
                                                step="1"
                                                value="<%= sharedEntitlement %>"
                                                required
                                            >

                                            <div class="form-note">
                                                hari
                                            </div>

                                        </div>

                                        <div class="shared-quota-item">
                                            <div class="shared-quota-label">Baki Carry Forward</div>
                                            <input
                                                type="number"
                                                name="carryForwardDays"
                                                min="<%= carryForwardUsed %>"
                                                step="1"
                                                value="<%= carryForwardDays %>"
                                                required
                                            >
                                            <div class="form-note">hari (termasuk <%= carryForwardUsed %> hari yang telah digunakan)</div>
                                        </div>

                                        <!-- TAHUNAN DIGUNAKAN -->

                                        <div class="shared-quota-item">

                                            <div class="shared-quota-label">
                                                Tahunan Digunakan
                                            </div>

                                            <span class="shared-used-value">
                                                <%= annualUsed %>
                                            </span>

                                            hari

                                        </div>

                                        <!-- KECEMASAN DIGUNAKAN -->

                                        <div class="shared-quota-item">

                                            <div class="shared-quota-label">
                                                Kecemasan Digunakan
                                            </div>

                                            <span class="shared-used-value">
                                                <%= emergencyUsed %>
                                            </span>

                                            hari

                                        </div>

                                        <!-- BAKI -->

                                        <div class="shared-quota-item">

                                            <div class="shared-quota-label">
                                                Baki Bersama
                                            </div>

                                            <span class="shared-remaining-value">
                                                <%= sharedRemaining %>
                                            </span>

                                            hari

                                        </div>

                                    </div>

                                    <div
                                        class="form-note"
                                        style="margin-top:10px;"
                                    >
                                        Baki bersama =
                                        (Baki carry forward − carry forward digunakan) + (Kuota tahun semasa − penggunaan tahun semasa).
                                    </div>

                                </div>

                                <!-- =================================
                                     OTHER LEAVE TYPES
                                     ================================= -->

                                <div class="balance-table-wrap">

                                    <table class="balance-table">

                                        <thead>

                                            <tr>

                                                <th>
                                                    Jenis Cuti
                                                </th>

                                                <th>
                                                    Kuota
                                                </th>

                                                <th>
                                                    Digunakan
                                                </th>

                                                <th>
                                                    Baki
                                                </th>

                                            </tr>

                                        </thead>

                                        <tbody>

                                        <%
                                            if (leaveTypes != null) {

                                                for (
                                                    java.util.Map<String, Object> lt :
                                                    leaveTypes
                                                ) {

                                                    Object typeIdObj =
                                                        lt.get("id");

                                                    if (
                                                        !(typeIdObj instanceof Number)
                                                    ) {
                                                        continue;
                                                    }

                                                    int leaveTypeId =
                                                        ((Number)
                                                            typeIdObj
                                                        ).intValue();

                                                    String leaveTypeName =
                                                        lt.get("name") == null
                                                            ? ""
                                                            : String.valueOf(
                                                                lt.get("name")
                                                            ).trim();

                                                    // =================================
                                                    // SHARED TYPES ALREADY ABOVE
                                                    // =================================

                                                    if (
                                                        "Cuti Tahunan".equalsIgnoreCase(
                                                            leaveTypeName
                                                        )
                                                        ||
                                                        "Cuti Kecemasan".equalsIgnoreCase(
                                                            leaveTypeName
                                                        )
                                                    ) {
                                                        continue;
                                                    }

                                                    java.util.Map<String, Object> balance =
                                                        findBalance(
                                                            balances,
                                                            leaveTypeId
                                                        );

                                                    int entitlement =
                                                        balance == null ||
                                                        balance.get("entitlement") == null
                                                            ? 0
                                                            : ((Number)
                                                                balance.get("entitlement")
                                                              ).intValue();

                                                    int usedDays =
                                                        balance == null ||
                                                        balance.get("usedDays") == null
                                                            ? 0
                                                            : ((Number)
                                                                balance.get("usedDays")
                                                              ).intValue();

                                                    int remainingDays =
                                                        Math.max(
                                                            0,
                                                            entitlement
                                                            -
                                                            usedDays
                                                        );

                                                    // =================================
                                                    // NO QUOTA
                                                    // =================================

                                                    boolean noQuota =
                                                        "Cuti Tanpa Rekod".equalsIgnoreCase(
                                                            leaveTypeName
                                                        )
                                                        ||
                                                        "Cuti Tanpa Gaji".equalsIgnoreCase(
                                                            leaveTypeName
                                                        )
                                                        ||
                                                        "Lain-lain".equalsIgnoreCase(
                                                            leaveTypeName
                                                        );
                                        %>

                                            <tr>

                                                <!-- LEAVE TYPE -->

                                                <td>

                                                    <strong>
                                                        <%= htmlEscape(
                                                            leaveTypeName
                                                        ) %>
                                                    </strong>

                                                </td>

                                                <% if (noQuota) { %>

                                                    <!-- =============================
                                                         NO QUOTA
                                                         ============================= -->

                                                    <td colspan="3">

                                                        <span class="no-quota-badge">
                                                            TIADA KUOTA
                                                        </span>

                                                        <div
                                                            class="form-note"
                                                            style="margin-top:5px;"
                                                        >
                                                            Staf boleh membuat permohonan tanpa had kuota.
                                                        </div>

                                                    </td>

                                                <% } else { %>

                                                    <!-- =============================
                                                         ENTITLEMENT
                                                         ============================= -->

                                                    <td>

                                                        <input
                                                            type="number"
                                                            name="entitlement_<%= leaveTypeId %>"
                                                            min="<%= usedDays %>"
                                                            step="1"
                                                            value="<%= entitlement %>"
                                                            required
                                                        >

                                                        <div class="form-note">
                                                            hari
                                                        </div>

                                                    </td>

                                                    <!-- =============================
                                                         USED
                                                         ============================= -->

                                                    <td>

                                                        <span class="balance-value">
                                                            <%= usedDays %>
                                                        </span>

                                                        hari

                                                    </td>

                                                    <!-- =============================
                                                         REMAINING
                                                         ============================= -->

                                                    <td>

                                                        <span class="remaining-value">
                                                            <%= remainingDays %>
                                                        </span>

                                                        hari

                                                        <div class="form-note">
                                                            Dikira automatik
                                                        </div>

                                                    </td>

                                                <% } %>

                                            </tr>

                                        <%
                                                }
                                            }
                                        %>

                                        </tbody>

                                    </table>

                                </div>

                                <!-- =================================
                                     NOTE
                                     ================================= -->

                                <div class="balance-note">

                                    Pentadbir hanya perlu mengubah

                                    <strong>
                                        kuota / kelayakan
                                    </strong>.

                                    Hari yang telah digunakan tidak boleh
                                    diubah melalui halaman ini dan baki
                                    akan dikira secara automatik oleh sistem.

                                    <br><br>

                                    <strong>
                                        Cuti Tahunan + Cuti Kecemasan
                                    </strong>

                                    menggunakan satu kuota bersama.

                                    <br>

                                    Contoh: kuota 50 hari,
                                    Tahunan digunakan 8 hari dan
                                    Kecemasan digunakan 2 hari,
                                    maka baki bersama ialah 40 hari.

                                    <br><br>

                                    <strong>
                                        Cuti Tanpa Rekod,
                                        Cuti Tanpa Gaji dan Lain-lain
                                    </strong>

                                    tidak mempunyai kuota.

                                </div>

                                <!-- =================================
                                     FOOTER
                                     ================================= -->

                                <div class="staff-modal-footer">

                                    <button
                                        type="button"
                                        class="staff-btn secondary"
                                        onclick="closeBalanceModal('<%= r.get("id") %>')"
                                    >
                                        Batal
                                    </button>

                                    <button
                                        type="submit"
                                        class="staff-btn primary"
                                    >
                                        Simpan Kuota
                                    </button>

                                </div>

                            </form>

                        </div>

                    </div>

                </div>

            <%
                    }
                }
            %>

            <!-- =================================================
                 ADD MODAL
                 ================================================= -->

            <div
                id="addBox"
                class="staff-modal"
            >

                <div class="staff-modal-box">

                    <!-- =========================================
                         HEADER
                         ========================================= -->

                    <div class="staff-modal-header">

                        <div class="staff-modal-heading">

                            <h2>
                                Tambah Pengguna
                            </h2>

                            <p>
                                Daftarkan akaun baharu ke dalam sistem PKB.
                            </p>

                        </div>

                        <button
                            type="button"
                            class="staff-modal-close"
                            onclick="closeAddModal()"
                        >
                            &times;
                        </button>

                    </div>

                    <!-- =========================================
                         BODY
                         ========================================= -->

                    <div class="staff-modal-body">

                        <form
                            method="post"
                            action="<%= request.getContextPath() %>/staff"
                            id="addStaffForm"
                        >

                            <input
                                type="hidden"
                                name="action"
                                value="add"
                            >

                            <div class="staff-form-grid">

                                <!-- NAME -->

                                <div class="staff-form-group">

                                    <label>
                                        Nama *
                                    </label>

                                    <input
                                        name="name"
                                        maxlength="120"
                                        autocomplete="name"
                                        placeholder="Nama penuh pengguna"
                                        required
                                    >

                                </div>

                                <!-- POSITION -->

                                <div class="staff-form-group">

                                    <label>
                                        Jawatan *
                                    </label>

                                    <input
                                        name="position"
                                        maxlength="150"
                                        placeholder="Contoh: Eksekutif"
                                        required
                                    >

                                </div>

                                <!-- EMAIL -->

                                <div class="staff-form-group full">

                                    <label>
                                        E-mel *
                                    </label>

                                    <input
                                        name="email"
                                        type="email"
                                        maxlength="160"
                                        autocomplete="email"
                                        placeholder="Contoh: nama@pkb.my"
                                        required
                                    >

                                </div>

                                <!-- ROLE -->

                                <div class="staff-form-group">

                                    <label>
                                        Jenis Pengguna *
                                    </label>

                                    <select
                                        id="addRole"
                                        name="role"
                                        onchange="updateAddFields()"
                                        required
                                    >

                                        <option value="STAFF">
                                            Staf
                                        </option>

                                        <option value="MANAGEMENT">
                                            Pengurusan
                                        </option>

                                        <option value="HR">
                                            Pentadbir Sistem
                                        </option>

                                    </select>

                                </div>

                                <!-- DEPARTMENT -->

                                <div
                                    class="staff-form-group"
                                    id="addDepartmentField"
                                >

                                    <label>
                                        Jabatan (pilihan)
                                    </label>

                                    <select
                                        id="addDepartment"
                                        name="department"
                                        onchange="filterAddHods()"
                                    >

                                        <option value="">
                                            Pilih Jabatan
                                        </option>

                                                                                <% if (departments != null) { for (java.util.Map<String, Object> departmentRow : departments) {
                                            String deptNameOption = String.valueOf(departmentRow.get("name")); %>
                                            <option value="<%= htmlEscape(deptNameOption) %>"><%= htmlEscape(deptNameOption) %></option>
                                        <% } } %>
                                    </select>

                                </div>

                                <!-- HOD -->

                                <div
                                    class="staff-form-group full"
                                    id="addHodField"
                                >

                                    <label>
                                        Ketua Unit
                                    </label>

                                    <select
                                        id="addHod"
                                        name="hodId"
                                    >

                                        <option value="">
                                            Tiada Ketua Unit
                                        </option>

                                        <%
                                            if (hods != null) {

                                                for (
                                                    java.util.Map<String, Object> hod :
                                                    hods
                                                ) {

                                                    String hodDepartment =
                                                        hod.get("department") == null
                                                            ? ""
                                                            : String.valueOf(
                                                                hod.get("department")
                                                            );
                                                    String hodRole = String.valueOf(hod.get("role"));
                                        %>

                                            <option
                                                value="<%= hod.get("id") %>"
                                                data-department="<%= htmlEscape(hodDepartment) %>"
                                                data-role="<%= htmlEscape(hodRole) %>"
                                                data-unit-head="<%= Boolean.TRUE.equals(hod.get("canBeUnitHead")) ? "1" : "0" %>"
                                            >
                                                <%= htmlEscape(
                                                    hod.get("name")
                                                ) %>
                                                -
                                                <%= "MANAGEMENT".equals(hodRole) ? "Pengurusan" : htmlEscape(departmentName(hodDepartment)) %>
                                            </option>

                                        <%
                                                }
                                            }
                                        %>

                                    </select>

                                    <div class="form-note">
                                        Pilih Ketua Unit bagi staf ini. Pilihan ini berasingan daripada Pegawai Semakan Cuti.
                                    </div>

                                </div>

                            </div>

                            <!-- =================================
                                 FOOTER
                                 ================================= -->

                            <div class="staff-modal-footer">

                                <button
                                    type="button"
                                    class="staff-btn secondary"
                                    onclick="closeAddModal()"
                                >
                                    Batal
                                </button>

                                <button
                                    type="submit"
                                    class="staff-btn primary"
                                >
                                    Tambah Pengguna
                                </button>

                            </div>

                        </form>

                    </div>

                </div>

            </div>

            <!-- =================================================
                 EDIT MODAL
                 ================================================= -->

            <div
                id="editBox"
                class="staff-modal"
            >

                <div class="staff-modal-box">

                    <!-- =========================================
                         HEADER
                         ========================================= -->

                    <div class="staff-modal-header">

                        <div class="staff-modal-heading">

                            <h2>
                                Kemaskini Pengguna
                            </h2>

                            <p>
                                Kemaskini maklumat dan peranan pengguna.
                            </p>

                        </div>

                        <button
                            type="button"
                            class="staff-modal-close"
                            onclick="closeEditModal()"
                        >
                            &times;
                        </button>

                    </div>

                    <!-- =========================================
                         BODY
                         ========================================= -->

                    <div class="staff-modal-body">

                        <form
                            method="post"
                            action="<%= request.getContextPath() %>/staff"
                            id="editStaffForm"
                        >

                            <input
                                type="hidden"
                                name="action"
                                value="edit"
                            >

                            <input
                                type="hidden"
                                id="editId"
                                name="id"
                            >

                            <div class="staff-form-grid">

                                <!-- NAME -->

                                <div class="staff-form-group">

                                    <label>
                                        Nama *
                                    </label>

                                    <input
                                        id="editName"
                                        name="name"
                                        maxlength="120"
                                        required
                                    >

                                </div>

                                <!-- POSITION -->

                                <div class="staff-form-group">

                                    <label>
                                        Jawatan *
                                    </label>

                                    <input
                                        id="editPosition"
                                        name="position"
                                        maxlength="150"
                                        required
                                    >

                                </div>

                                <!-- EMAIL -->

                                <div class="staff-form-group full">

                                    <label>
                                        E-mel *
                                    </label>

                                    <input
                                        id="editEmail"
                                        name="email"
                                        type="email"
                                        maxlength="160"
                                        required
                                    >

                                </div>

                                <!-- ROLE -->

                                <div class="staff-form-group">

                                    <label>
                                        Jenis Pengguna *
                                    </label>

                                    <select
                                        id="editRole"
                                        name="role"
                                        onchange="updateEditFields()"
                                        required
                                    >

                                        <option value="STAFF">
                                            Staf
                                        </option>

                                        <option value="MANAGEMENT">
                                            Pengurusan
                                        </option>

                                        <option value="HR">
                                            Pentadbir Sistem
                                        </option>

                                    </select>

                                </div>

                                <!-- DEPARTMENT -->

                                <div
                                    class="staff-form-group"
                                    id="editDepartmentField"
                                >

                                    <label>
                                        Jabatan (pilihan)
                                    </label>

                                    <select
                                        id="editDepartment"
                                        name="department"
                                        onchange="filterEditHods()"
                                    >

                                        <option value="">
                                            Pilih Jabatan
                                        </option>

                                                                                <% if (departments != null) { for (java.util.Map<String, Object> departmentRow : departments) {
                                            String deptNameOption = String.valueOf(departmentRow.get("name")); %>
                                            <option value="<%= htmlEscape(deptNameOption) %>"><%= htmlEscape(deptNameOption) %></option>
                                        <% } } %>
                                    </select>

                                </div>

                                <!-- HOD -->

                                <div
                                    class="staff-form-group full"
                                    id="editHodField"
                                >

                                    <label>
                                        Ketua Unit
                                    </label>

                                    <select
                                        id="editHod"
                                        name="hodId"
                                    >

                                        <option value="">
                                            Tiada Ketua Unit
                                        </option>

                                        <%
                                            if (hods != null) {

                                                for (
                                                    java.util.Map<String, Object> hod :
                                                    hods
                                                ) {

                                                    String hodDepartment =
                                                        hod.get("department") == null
                                                            ? ""
                                                            : String.valueOf(
                                                                hod.get("department")
                                                            );
                                                    String hodRole = String.valueOf(hod.get("role"));
                                        %>

                                            <option
                                                value="<%= hod.get("id") %>"
                                                data-department="<%= htmlEscape(hodDepartment) %>"
                                                data-role="<%= htmlEscape(hodRole) %>"
                                                data-unit-head="<%= Boolean.TRUE.equals(hod.get("canBeUnitHead")) ? "1" : "0" %>"
                                            >
                                                <%= htmlEscape(
                                                    hod.get("name")
                                                ) %>
                                                -
                                                <%= "MANAGEMENT".equals(hodRole) ? "Pengurusan" : htmlEscape(departmentName(hodDepartment)) %>
                                            </option>

                                        <%
                                                }
                                            }
                                        %>

                                    </select>

                                    <div class="form-note">
                                        Pilih Ketua Unit bagi staf ini. Pilihan ini berasingan daripada Pegawai Semakan Cuti.
                                    </div>

                                </div>

                            </div>

                            <!-- =================================
                                 FOOTER
                                 ================================= -->

                            <div class="staff-modal-footer">

                                <button
                                    type="button"
                                    class="staff-btn secondary"
                                    onclick="closeEditModal()"
                                >
                                    Batal
                                </button>

                                <button
                                    type="submit"
                                    class="staff-btn primary"
                                >
                                    Simpan Perubahan
                                </button>

                            </div>

                        </form>

                    </div>

                </div>

            </div>

        </div>

    </main>

</div><script>

// =============================================================
// BODY
// =============================================================

function lockBody() {
    document.body.style.overflow = "hidden";
}

function unlockBody() {

    const opened =
        document.querySelector(
            ".staff-modal.show"
        );

    if (!opened) {
        document.body.style.overflow = "";
    }
}

// =============================================================
// ADD MODAL
// =============================================================

function openAddModal() {

    document
        .getElementById(
            "addStaffForm"
        )
        .reset();

    document
        .getElementById(
            "addRole"
        )
        .value =
            "STAFF";

    updateAddFields();

    document
        .getElementById(
            "addBox"
        )
        .classList
        .add(
            "show"
        );

    lockBody();
}

function closeAddModal() {

    document
        .getElementById(
            "addBox"
        )
        .classList
        .remove(
            "show"
        );

    unlockBody();
}

// =============================================================
// ADD ROLE
// =============================================================

function copyTemporaryPassword() {
    var password = document.getElementById("temporaryPasswordValue");
    var status = document.getElementById("temporaryPasswordCopyStatus");
    if (!password || !status) return;

    navigator.clipboard.writeText(password.textContent.trim())
        .then(function() {
            status.textContent = "Kata laluan disalin.";
        })
        .catch(function() {
            status.textContent = "Tidak dapat menyalin. Sila pilih dan salin kata laluan secara manual.";
        });
}

function updateAddFields() {
    const role = document.getElementById("addRole").value;
    const departmentField = document.getElementById("addDepartmentField");
    const department = document.getElementById("addDepartment");
    const hodField = document.getElementById("addHodField");
    const hod = document.getElementById("addHod");

    departmentField.classList.remove("field-hidden");
    department.required = false;
    hodField.classList.toggle("field-hidden", role !== "STAFF");
    hod.required = false;
    if (role === "STAFF") {
        filterAddHods();
    } else {
        hod.value = "";
    }
}
// =============================================================
// FILTER ADD HOD
// =============================================================

function filterAddHods() {

    const department =
        document
            .getElementById(
                "addDepartment"
            )
            .value;

    const hodSelect =
        document
            .getElementById(
                "addHod"
            );

    const options =
        hodSelect.querySelectorAll(
            "option"
        );

    // Reset HOD whenever department changes
    hodSelect.value =
        "";

    options.forEach(
        function(option) {

            // Always show "Tiada Ketua Unit"
            if (
                option.value === ""
            ) {

                option.hidden =
                    false;

                return;
            }

            option.hidden = option.dataset.unitHead !== "1" ||
                (option.dataset.department !== department && option.dataset.role !== "MANAGEMENT");
        }
    );
}

// =============================================================
// EDIT MODAL
// =============================================================

function openEditModal(button) {

    const id =
        button.dataset.id;

    const staffName =
        button.dataset.name;

    const position =
        button.dataset.position;

    const email =
        button.dataset.email;

    const role =
        button.dataset.role;

    const department =
        button.dataset.department;

    const hodId =
        button.dataset.hodId;

    // =========================================================
    // SET VALUES
    // =========================================================

    document
        .getElementById(
            "editId"
        )
        .value =
            id;

    document
        .getElementById(
            "editName"
        )
        .value =
            staffName;

    document
        .getElementById(
            "editPosition"
        )
        .value =
            position;

    document
        .getElementById(
            "editEmail"
        )
        .value =
            email;

    document
        .getElementById(
            "editRole"
        )
        .value =
            role;

    document
        .getElementById(
            "editDepartment"
        )
        .value =
            department;

    // Update visible fields based on role
    updateEditFields();

    // =========================================================
    // STAFF HOD
    // =========================================================

    if (
        role === "STAFF"
    ) {

        filterEditHods();

        document
            .getElementById(
                "editHod"
            )
            .value =
                hodId;
    }

    // =========================================================
    // SHOW MODAL
    // =========================================================

    document
        .getElementById(
            "editBox"
        )
        .classList
        .add(
            "show"
        );

    lockBody();
}

function closeEditModal() {

    document
        .getElementById(
            "editBox"
        )
        .classList
        .remove(
            "show"
        );

    unlockBody();
}

// =============================================================
// EDIT ROLE
// =============================================================

function updateEditFields() {
    const role = document.getElementById("editRole").value;
    const departmentField = document.getElementById("editDepartmentField");
    const department = document.getElementById("editDepartment");
    const hodField = document.getElementById("editHodField");
    const hod = document.getElementById("editHod");

    departmentField.classList.remove("field-hidden");
    department.required = false;
    hodField.classList.toggle("field-hidden", role !== "STAFF");
    hod.required = false;
    if (role === "STAFF") {
        filterEditHods();
    } else {
        hod.value = "";
    }
}
// =============================================================
// FILTER EDIT HOD
// =============================================================

function filterEditHods() {

    const department =
        document
            .getElementById(
                "editDepartment"
            )
            .value;

    const hodSelect =
        document
            .getElementById(
                "editHod"
            );

    const currentValue =
        hodSelect.value;

    const options =
        hodSelect.querySelectorAll(
            "option"
        );

    options.forEach(
        function(option) {

            // Always show "Tiada Ketua Unit"
            if (
                option.value === ""
            ) {

                option.hidden =
                    false;

                return;
            }

            option.hidden = option.dataset.unitHead !== "1" ||
                (option.dataset.department !== department && option.dataset.role !== "MANAGEMENT");
        }
    );

    // =========================================================
    // KEEP CURRENT HOD IF STILL VALID
    // =========================================================

    const selectedOption =
        hodSelect.querySelector(
            'option[value="' +
            currentValue +
            '"]'
        );

    if (
        selectedOption &&
        !selectedOption.hidden
    ) {

        hodSelect.value =
            currentValue;

    } else {

        hodSelect.value =
            "";
    }
}

// =============================================================
// QUOTA MODAL
// =============================================================

function openBalanceModal(userId) {

    const box =
        document.getElementById(
            "balanceBox-" +
            userId
        );

    if (box) {

        box.classList.add(
            "show"
        );

        lockBody();
    }
}

function closeBalanceModal(userId) {

    const box =
        document.getElementById(
            "balanceBox-" +
            userId
        );

    if (box) {

        box.classList.remove(
            "show"
        );

        unlockBody();
    }
}

// =============================================================
// FILTER, SEARCH AND SORT STAFF LIST
// =============================================================

const staffSearch = document.getElementById("staffSearch");
const staffDepartmentFilter = document.getElementById("staffDepartmentFilter");
const staffRoleFilter = document.getElementById("staffRoleFilter");
const staffStatusFilter = document.getElementById("staffStatusFilter");
const staffSortFilter = document.getElementById("staffSortFilter");
const staffRowsBody = document.querySelector("#staffTable tbody");

function updateStaffList() {
    const keyword = (staffSearch?.value || "").trim().toLowerCase();
    const department = (staffDepartmentFilter?.value || "").trim().toLowerCase();
    const role = (staffRoleFilter?.value || "").trim().toUpperCase();
    const active = staffStatusFilter?.value ?? "1";
    const rows = Array.from(document.querySelectorAll(".staff-row"));
    let visible = 0;

    rows.forEach(function(row) {
        const text = row.textContent.toLowerCase();
        const matchesSearch = text.includes(keyword);
        const matchesDepartment = !department || (row.dataset.department || "").trim().toLowerCase() === department;
        const matchesRole = !role || (row.dataset.role || "").toUpperCase() === role;
        const matchesStatus = active === "" || (row.dataset.active || "1") === active;
        const matches = matchesSearch && matchesDepartment && matchesRole && matchesStatus;
        row.style.display = matches ? "" : "none";
        if (matches) visible++;
    });

    const sortBy = staffSortFilter?.value || "name";
    const roleOrder = {HR: 0, MANAGEMENT: 1, STAFF: 2};
    rows.sort(function(a, b) {
        let first;
        let second;
        if (sortBy === "department") {
            first = a.dataset.department || "";
            second = b.dataset.department || "";
        } else if (sortBy === "role") {
            return (roleOrder[a.dataset.role] ?? 9) - (roleOrder[b.dataset.role] ?? 9)
                || (a.dataset.name || "").localeCompare(b.dataset.name || "");
        } else if (sortBy === "appointment") {
            first = a.dataset.appointment || "9999-12-31";
            second = b.dataset.appointment || "9999-12-31";
        } else {
            first = a.dataset.name || "";
            second = b.dataset.name || "";
        }
        return first.localeCompare(second, "ms")
            || (a.dataset.name || "").localeCompare(b.dataset.name || "", "ms");
    });
    if (staffRowsBody) rows.forEach(row => staffRowsBody.appendChild(row));

    const counter = document.getElementById("visibleStaffCount");
    if (counter) counter.textContent = visible;
    const noSearch = document.getElementById("staffNoSearch");
    if (noSearch) noSearch.style.display = rows.length > 0 && visible === 0 ? "block" : "none";
}

staffSearch?.addEventListener("input", updateStaffList);
staffDepartmentFilter?.addEventListener("change", updateStaffList);
staffRoleFilter?.addEventListener("change", updateStaffList);
staffStatusFilter?.addEventListener("change", updateStaffList);
staffSortFilter?.addEventListener("change", updateStaffList);
updateStaffList();

// =============================================================
// WHOLE NUMBER QUOTA ONLY
// =============================================================

document
    .querySelectorAll(
        '.quota-form input[type="number"]'
    )
    .forEach(
        function(input) {

            input.addEventListener(
                "input",
                function() {

                    if (
                        this.value.includes(
                            "."
                        )
                    ) {

                        this.value =
                            this.value
                                .split(
                                    "."
                                )[0];
                    }
                }
            );
        }
    );

// =============================================================
// LIVE SHARED QUOTA CALCULATION
// =============================================================

document
    .querySelectorAll(
        ".quota-form"
    )
    .forEach(
        function(form) {

            const sharedInput =
                form.querySelector(
                    'input[name="sharedEntitlement"]'
                );

            const carryForwardInput =
                form.querySelector('input[name="carryForwardDays"]');

            const remainingDisplay =
                form.querySelector(
                    ".shared-remaining-value"
                );

            const usedDisplays =
                form.querySelectorAll(
                    ".shared-used-value"
                );

            if (
                sharedInput &&
                remainingDisplay &&
                usedDisplays.length >= 2
            ) {

                const annualUsed =
                    parseInt(
                        usedDisplays[0]
                            .textContent
                            .trim(),
                        10
                    ) || 0;

                const emergencyUsed =
                    parseInt(
                        usedDisplays[1]
                            .textContent
                            .trim(),
                        10
                    ) || 0;

                const totalUsed =
                    annualUsed +
                    emergencyUsed;

                const carryForwardUsed = carryForwardInput
                    ? parseInt(carryForwardInput.min, 10) || 0
                    : 0;
                const currentYearUsed = Math.max(0, totalUsed - carryForwardUsed);

                function updateSharedRemaining() {

                    const entitlement =
                        parseInt(
                            sharedInput.value,
                            10
                        ) || 0;

                    const carryForwardDays = carryForwardInput
                        ? parseInt(carryForwardInput.value, 10) || 0
                        : 0;
                    const remaining = Math.max(0, carryForwardDays - carryForwardUsed)
                        + Math.max(0, entitlement - currentYearUsed);

                    remainingDisplay.textContent =
                        remaining;
                }

                sharedInput.addEventListener(
                    "input",
                    updateSharedRemaining
                );
                carryForwardInput?.addEventListener("input", updateSharedRemaining);
            }
        }
    );

// =============================================================
// LIVE OTHER LEAVE BALANCE CALCULATION
// =============================================================

document
    .querySelectorAll(
        ".balance-table tbody tr"
    )
    .forEach(
        function(row) {

            const entitlementInput =
                row.querySelector(
                    'input[type="number"]'
                );

            const usedElement =
                row.querySelector(
                    ".balance-value"
                );

            const remainingElement =
                row.querySelector(
                    ".remaining-value"
                );

            if (
                entitlementInput &&
                usedElement &&
                remainingElement
            ) {

                const used =
                    parseInt(
                        usedElement
                            .textContent
                            .trim(),
                        10
                    ) || 0;

                function updateRemaining() {

                    const entitlement =
                        parseInt(
                            entitlementInput.value,
                            10
                        ) || 0;

                    const remaining =
                        Math.max(
                            0,
                            entitlement -
                            used
                        );

                    remainingElement.textContent =
                        remaining;
                }

                entitlementInput.addEventListener(
                    "input",
                    updateRemaining
                );
            }
        }
    );

// =============================================================
// CLICK OUTSIDE MODAL
// =============================================================

window.addEventListener(
    "click",
    function(event) {

        document
            .querySelectorAll(
                ".staff-modal.show"
            )
            .forEach(
                function(box) {

                    if (
                        event.target ===
                        box
                    ) {

                        box.classList.remove(
                            "show"
                        );

                        unlockBody();
                    }
                }
            );
    }
);

// =============================================================
// ESC KEY
// =============================================================

document.addEventListener(
    "keydown",
    function(event) {

        if (
            event.key ===
            "Escape"
        ) {

            document
                .querySelectorAll(
                    ".staff-modal.show"
                )
                .forEach(
                    function(box) {

                        box.classList.remove(
                            "show"
                        );
                    }
                );

            unlockBody();
        }
    }
);

// =============================================================
// INITIAL
// =============================================================

updateAddFields();

const permissionStaff = Array.from(document.querySelectorAll("[data-staff-option]")).map((item) => ({
    id: item.dataset.id,
    label: item.dataset.label,
    name: item.dataset.name,
    unitHead: item.dataset.canBeUnitHead === "true",
    leaveApprover: item.dataset.canBeLeaveApprover === "true"
}));

document.querySelectorAll("[data-permission-picker]").forEach((card) => {
    const inputName = card.dataset.inputName;
    const roleKey = card.dataset.eligibility === "canBeUnitHead" ? "unitHead" : "leaveApprover";
    const search = card.querySelector('input[type="search"]');
    const list = card.querySelector(".permission-suggestions");
    const selected = card.querySelector(".permission-selected");
    const chosen = new Map();

    const drawSelected = () => {
        selected.replaceChildren();
        if (!chosen.size) {
            const empty = document.createElement("span");
            empty.className = "permission-empty";
            empty.textContent = "Tiada staf dipilih";
            selected.append(empty);
        }
        chosen.forEach((person) => {
            const chip = document.createElement("span");
            chip.className = "permission-chip";
            const label = document.createElement("span");
            label.textContent = person.label;
            const remove = document.createElement("button");
            remove.type = "button";
            remove.setAttribute("aria-label", `Buang ${person.name}`);
            remove.textContent = "×";
            remove.addEventListener("click", () => {
                chosen.delete(person.id);
                drawSelected();
                drawSuggestions();
            });
            chip.append(label, remove);
            selected.append(chip);
            const hidden = document.createElement("input");
            hidden.type = "hidden";
            hidden.name = inputName;
            hidden.value = person.id;
            selected.append(hidden);
        });
    };

    const drawSuggestions = () => {
        const query = search.value.trim().toLocaleLowerCase();
        const matches = permissionStaff.filter((person) =>
            !chosen.has(person.id) && person.label.toLocaleLowerCase().includes(query)
        ).slice(0, 40);
        list.replaceChildren();
        if (!matches.length) {
            const empty = document.createElement("div");
            empty.className = "permission-no-results";
            empty.textContent = "Tiada staf ditemui";
            list.append(empty);
        } else {
            matches.forEach((person) => {
                const option = document.createElement("button");
                option.type = "button";
                option.className = "permission-suggestion";
                option.setAttribute("role", "option");
                option.textContent = person.label;
                option.addEventListener("click", () => {
                    chosen.set(person.id, person);
                    search.value = "";
                    drawSelected();
                    drawSuggestions();
                    search.focus();
                });
                list.append(option);
            });
        }
        list.classList.add("open");
    };

    permissionStaff.filter((person) => person[roleKey]).forEach((person) => chosen.set(person.id, person));
    drawSelected();
    search.addEventListener("focus", drawSuggestions);
    search.addEventListener("input", drawSuggestions);
    search.addEventListener("keydown", (event) => {
        if (event.key === "Escape") list.classList.remove("open");
        if (event.key === "Enter" && list.querySelector(".permission-suggestion")) {
            event.preventDefault();
            list.querySelector(".permission-suggestion").click();
        }
    });
    document.addEventListener("click", (event) => {
        if (!card.contains(event.target)) list.classList.remove("open");
    });
});

</script>

</body>
</html>
