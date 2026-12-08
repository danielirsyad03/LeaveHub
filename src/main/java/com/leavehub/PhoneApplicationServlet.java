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
import java.sql.SQLException;
import java.sql.Statement;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.UUID;

@WebServlet(urlPatterns = {"/phone-apply", "/my-phone-applications", "/phone-approval", "/phone-print", "/phone-devices"})
public class PhoneApplicationServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;

    private int userId(HttpServletRequest request) {
        return ((Number) request.getSession().getAttribute("userId")).intValue();
    }

    private boolean signedIn(HttpServletRequest request, HttpServletResponse response) throws IOException {
        HttpSession session = request.getSession(false);
        if (session == null || session.getAttribute("userId") == null) {
            response.sendRedirect(request.getContextPath() + "/");
            return false;
        }
        return true;
    }

    private boolean requireHr(HttpServletRequest request, HttpServletResponse response) throws IOException {
        if (!signedIn(request, response)) return false;
        if (!"HR".equalsIgnoreCase(String.valueOf(request.getSession().getAttribute("userRole")))) {
            response.sendError(HttpServletResponse.SC_FORBIDDEN);
            return false;
        }
        return true;
    }

    private Map<String, Object> row(ResultSet result) throws SQLException {
        Map<String, Object> values = new HashMap<>();
        for (int i = 1; i <= result.getMetaData().getColumnCount(); i++) {
            values.put(result.getMetaData().getColumnLabel(i), result.getObject(i));
        }
        return values;
    }

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        if (!signedIn(request, response)) return;
        String path = request.getServletPath();

        try (Connection connection = DBConnection.getConnection()) {
            PhoneDeviceAvailabilityUtil.releaseExpiredAssignments(connection);
            if ("/phone-apply".equals(path)) {
                try (PreparedStatement statement = connection.prepareStatement(
                        "SELECT name, position FROM users WHERE id = ?")) {
                    statement.setInt(1, userId(request));
                    try (ResultSet result = statement.executeQuery()) {
                        if (result.next()) {
                            request.setAttribute("name", result.getString("name"));
                            request.setAttribute("position", result.getString("position"));
                        }
                    }
                }
                List<Map<String, Object>> devices = new ArrayList<>();
                try (PreparedStatement statement = connection.prepareStatement(
                        "SELECT id, asset_code, device_model FROM phone_devices WHERE availability_status = 'AVAILABLE' ORDER BY device_model, asset_code");
                     ResultSet result = statement.executeQuery()) {
                    while (result.next()) devices.add(row(result));
                }
                request.setAttribute("devices", devices);
                request.getRequestDispatcher("/phone-apply.jsp").forward(request, response);
                return;
            }

            if ("/phone-devices".equals(path)) {
                if (!requireHr(request, response)) return;
                List<Map<String, Object>> devices = new ArrayList<>();
                try (PreparedStatement statement = connection.prepareStatement(
                        "SELECT d.*, u.name AS created_by_name FROM phone_devices d LEFT JOIN users u ON u.id=d.created_by ORDER BY d.created_at DESC");
                     ResultSet result = statement.executeQuery()) {
                    while (result.next()) devices.add(row(result));
                }
                request.setAttribute("devices", devices);
                request.getRequestDispatcher("/phone-devices.jsp").forward(request, response);
                return;
            }

            if ("/phone-print".equals(path)) {
                int id = Integer.parseInt(request.getParameter("id"));
                String sql = "SELECT a.*, u.name AS applicant_name, u.position AS applicant_position, d.asset_code, reviewer.name AS reviewer_name "
                        + "FROM phone_applications a JOIN users u ON u.id=a.user_id LEFT JOIN phone_devices d ON d.id=a.device_id "
                        + "LEFT JOIN users reviewer ON reviewer.id=a.reviewed_by "
                        + "WHERE a.id=? AND (a.user_id=? OR ?='HR')";
                try (PreparedStatement statement = connection.prepareStatement(sql)) {
                    statement.setInt(1, id);
                    statement.setInt(2, userId(request));
                    statement.setString(3, String.valueOf(request.getSession().getAttribute("userRole")));
                    try (ResultSet result = statement.executeQuery()) {
                        if (!result.next()) {
                            response.sendError(HttpServletResponse.SC_NOT_FOUND);
                            return;
                        }
                        request.setAttribute("application", row(result));
                    }
                }
                request.getRequestDispatcher("/phone-print.jsp").forward(request, response);
                return;
            }

            boolean admin = "/phone-approval".equals(path);
            if (admin && !requireHr(request, response)) return;
            String sql = "SELECT a.*, u.name AS applicant_name, u.position AS applicant_position FROM phone_applications a "
                    + "JOIN users u ON u.id=a.user_id "
                    + (admin ? "ORDER BY (a.status='PENDING') DESC, a.created_at DESC"
                             : "WHERE a.user_id=? ORDER BY a.created_at DESC");
            List<Map<String, Object>> applications = new ArrayList<>();
            try (PreparedStatement statement = connection.prepareStatement(sql)) {
                if (!admin) statement.setInt(1, userId(request));
                try (ResultSet result = statement.executeQuery()) {
                    while (result.next()) applications.add(row(result));
                }
            }
            request.setAttribute("applications", applications);
            request.setAttribute("admin", admin);
            request.getRequestDispatcher("/phone-applications.jsp").forward(request, response);
        } catch (NumberFormatException e) {
            response.sendError(HttpServletResponse.SC_BAD_REQUEST);
        } catch (SQLException e) {
            throw new ServletException("Tidak dapat memuatkan permohonan telefon pintar.", e);
        }
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        request.setCharacterEncoding("UTF-8");
        if (!signedIn(request, response)) return;
        String path = request.getServletPath();

        try (Connection connection = DBConnection.getConnection()) {
            PhoneDeviceAvailabilityUtil.releaseExpiredAssignments(connection);
            if ("/phone-devices".equals(path)) {
                if (!requireHr(request, response)) return;
                saveDevice(request, response, connection);
                return;
            }
            if ("/phone-apply".equals(path)) {
                submitApplication(request, response, connection);
                return;
            }
            if (!"/phone-approval".equals(path) || !requireHr(request, response)) return;
            reviewApplication(request, response, connection);
        } catch (NumberFormatException e) {
            response.sendError(HttpServletResponse.SC_BAD_REQUEST, "Nombor permohonan atau peranti tidak sah.");
        } catch (SQLException e) {
            throw new ServletException("Tidak dapat menyimpan maklumat telefon pintar.", e);
        }
    }

    private void submitApplication(HttpServletRequest request, HttpServletResponse response, Connection connection)
            throws SQLException, IOException {
        String identityNo = value(request, "identity_no");
        String phoneNo = value(request, "phone_no");
        String purpose = value(request, "purpose");
        String startValue = value(request, "start_date");
        String endValue = value(request, "end_date");
        String acknowledgment = value(request, "acknowledge");
        if (identityNo.isBlank() || phoneNo.isBlank() || purpose.isBlank()
                || startValue.isBlank() || endValue.isBlank() || value(request, "device_id").isBlank()
                || !"yes".equals(acknowledgment)) {
            response.sendError(HttpServletResponse.SC_BAD_REQUEST, "Sila lengkapkan maklumat dan pengakuan permohonan.");
            return;
        }

        int deviceId = Integer.parseInt(value(request, "device_id"));
        Date startDate;
        Date endDate;
        try {
            startDate = Date.valueOf(startValue);
            endDate = Date.valueOf(endValue);
        } catch (IllegalArgumentException e) {
            response.sendError(HttpServletResponse.SC_BAD_REQUEST, "Tarikh tidak sah.");
            return;
        }
        if (endDate.before(startDate)) {
            response.sendError(HttpServletResponse.SC_BAD_REQUEST, "Tarikh tamat tidak boleh sebelum tarikh mula.");
            return;
        }

        connection.setAutoCommit(false);
        try {
            String model;
            String serial;
            String imei;
            try (PreparedStatement statement = connection.prepareStatement(
                    "SELECT device_model, serial_no, imei FROM phone_devices WHERE id=? AND availability_status='AVAILABLE' FOR UPDATE")) {
                statement.setInt(1, deviceId);
                try (ResultSet result = statement.executeQuery()) {
                    if (!result.next()) {
                        connection.rollback();
                        response.sendError(HttpServletResponse.SC_CONFLICT,
                                "Telefon ini tidak lagi tersedia. Sila pilih peranti yang lain.");
                        return;
                    }
                    model = result.getString("device_model");
                    serial = result.getString("serial_no");
                    imei = result.getString("imei");
                }
            }
            int applicationId;
            String applicationNo = "PKB-TEL-" + UUID.randomUUID().toString().substring(0, 12).toUpperCase(Locale.ROOT);
            try (PreparedStatement statement = connection.prepareStatement(
                    "INSERT INTO phone_applications(application_no,user_id,device_id,identity_no,device_model,serial_no,imei,phone_no,start_date,end_date,purpose) "
                            + "VALUES(?,?,?,?,?,?,?,?,?,?,?)", Statement.RETURN_GENERATED_KEYS)) {
                statement.setString(1, applicationNo);
                statement.setInt(2, userId(request));
                statement.setInt(3, deviceId);
                statement.setString(4, identityNo);
                statement.setString(5, model);
                statement.setString(6, serial);
                statement.setString(7, imei);
                statement.setString(8, phoneNo);
                statement.setDate(9, startDate);
                statement.setDate(10, endDate);
                statement.setString(11, purpose);
                statement.executeUpdate();
                try (ResultSet keys = statement.getGeneratedKeys()) {
                    if (!keys.next()) throw new SQLException("Application ID was not generated.");
                    applicationId = keys.getInt(1);
                }
            }
            try (PreparedStatement statement = connection.prepareStatement(
                    "UPDATE phone_devices SET availability_status='PENDING' WHERE id=? AND availability_status='AVAILABLE'")) {
                statement.setInt(1, deviceId);
                if (statement.executeUpdate() != 1) throw new SQLException("Device availability changed.");
            }
            ActivityLogUtil.log(connection, request, "CREATE_PHONE_APPLICATION",
                    "Menghantar permohonan telefon pintar " + applicationNo + " untuk " + model,
                    "PHONE_APPLICATION", applicationId);
            NotificationUtil.createForRole(connection, "HR", null,
                    "PHONE_APPLICATION_PENDING", "Permohonan Telefon Pintar Baharu",
                    applicationNo + " telah dihantar dan menunggu kelulusan pentadbiran.",
                    "PHONE_APPLICATION", applicationId);
            NotificationUtil.create(connection, userId(request), "PHONE_APPLICATION_SUBMITTED",
                    "Permohonan Telefon Pintar Dihantar",
                    "Permohonan " + applicationNo + " telah dihantar kepada pentadbiran.",
                    "PHONE_APPLICATION", applicationId);
            connection.commit();
        } catch (SQLException e) {
            connection.rollback();
            throw e;
        } finally {
            connection.setAutoCommit(true);
        }
        response.sendRedirect(request.getContextPath() + "/my-phone-applications?success=1");
    }

    private void reviewApplication(HttpServletRequest request, HttpServletResponse response, Connection connection)
            throws SQLException, IOException {
        int applicationId = Integer.parseInt(value(request, "id"));
        String action = value(request, "action");
        if (!"approve".equals(action) && !"reject".equals(action)) {
            response.sendError(HttpServletResponse.SC_BAD_REQUEST);
            return;
        }
        connection.setAutoCommit(false);
        try {
            Integer deviceId = null;
            int applicantId;
            String applicationNo;
            String deviceModel;
            try (PreparedStatement statement = connection.prepareStatement(
                    "SELECT device_id,user_id,application_no,device_model FROM phone_applications WHERE id=? AND status='PENDING' FOR UPDATE")) {
                statement.setInt(1, applicationId);
                try (ResultSet result = statement.executeQuery()) {
                    if (!result.next()) {
                        connection.rollback();
                        response.sendError(HttpServletResponse.SC_CONFLICT, "Permohonan telah diproses.");
                        return;
                    }
                    int value = result.getInt("device_id");
                    if (!result.wasNull()) deviceId = value;
                    applicantId = result.getInt("user_id");
                    applicationNo = result.getString("application_no");
                    deviceModel = result.getString("device_model");
                }
            }
            boolean approve = "approve".equals(action);
            try (PreparedStatement statement = connection.prepareStatement(
                    "UPDATE phone_applications SET status=?,reviewed_by=?,reviewed_at=NOW(),admin_remarks=? WHERE id=? AND status='PENDING'")) {
                statement.setString(1, approve ? "APPROVED" : "REJECTED");
                statement.setInt(2, userId(request));
                statement.setString(3, value(request, "remarks"));
                statement.setInt(4, applicationId);
                if (statement.executeUpdate() != 1) throw new SQLException("Application decision was not saved.");
            }
            if (deviceId != null) {
                try (PreparedStatement statement = connection.prepareStatement(
                        "UPDATE phone_devices SET availability_status=? WHERE id=? AND availability_status='PENDING'")) {
                    statement.setString(1, approve ? "ASSIGNED" : "AVAILABLE");
                    statement.setInt(2, deviceId);
                    statement.executeUpdate();
                }
            }
            String actionName = approve ? "APPROVE_PHONE_APPLICATION" : "REJECT_PHONE_APPLICATION";
            String decisionLabel = approve ? "diluluskan" : "tidak diluluskan";
            ActivityLogUtil.log(connection, request, actionName,
                    "Permohonan telefon pintar " + applicationNo + " (" + deviceModel + ") " + decisionLabel,
                    "PHONE_APPLICATION", applicationId);
            NotificationUtil.markReferenceTypeRead(connection, "PHONE_APPLICATION", applicationId,
                    "PHONE_APPLICATION_PENDING");
            NotificationUtil.create(connection, applicantId,
                    approve ? "PHONE_APPLICATION_APPROVED" : "PHONE_APPLICATION_REJECTED",
                    approve ? "Permohonan Telefon Pintar Diluluskan" : "Permohonan Telefon Pintar Tidak Diluluskan",
                    "Permohonan " + applicationNo + " untuk " + deviceModel + " telah " + decisionLabel + ".",
                    "PHONE_APPLICATION", applicationId);
            connection.commit();
        } catch (SQLException e) {
            connection.rollback();
            throw e;
        } finally {
            connection.setAutoCommit(true);
        }
        response.sendRedirect(request.getContextPath() + "/phone-approval");
    }

    private void saveDevice(HttpServletRequest request, HttpServletResponse response, Connection connection)
            throws SQLException, IOException {
        String action = value(request, "action");
        if ("add".equals(action)) {
            String model = value(request, "device_model");
            String serial = value(request, "serial_no");
            String imei = value(request, "imei");
            if (model.isBlank() || serial.isBlank() || imei.isBlank()) {
                response.sendError(HttpServletResponse.SC_BAD_REQUEST, "Lengkapkan semua butiran peranti.");
                return;
            }
            String assetCode;
            connection.setAutoCommit(false);
            try {
                int deviceId;
                String temporaryCode = "TMP-" + UUID.randomUUID().toString();
                try (PreparedStatement statement = connection.prepareStatement(
                        "INSERT INTO phone_devices(asset_code,device_model,serial_no,imei,created_by) VALUES(?,?,?,?,?)",
                        Statement.RETURN_GENERATED_KEYS)) {
                    statement.setString(1, temporaryCode);
                    statement.setString(2, model);
                    statement.setString(3, serial);
                    statement.setString(4, imei);
                    statement.setInt(5, userId(request));
                    statement.executeUpdate();
                    try (ResultSet keys = statement.getGeneratedKeys()) {
                        if (!keys.next()) throw new SQLException("Device ID was not generated.");
                        deviceId = keys.getInt(1);
                    }
                }
                assetCode = "PKB-TEL-" + String.format(Locale.ROOT, "%04d", deviceId);
                try (PreparedStatement statement = connection.prepareStatement(
                        "UPDATE phone_devices SET asset_code=? WHERE id=?")) {
                    statement.setString(1, assetCode);
                    statement.setInt(2, deviceId);
                    if (statement.executeUpdate() != 1) throw new SQLException("Asset code was not saved.");
                }
                ActivityLogUtil.log(connection, request, "CREATE_PHONE_DEVICE",
                        "Mendaftarkan peranti telefon pintar " + assetCode + " (" + model + ")",
                        "PHONE_DEVICE", deviceId);
                connection.commit();
            } catch (SQLException e) {
                connection.rollback();
                throw e;
            } finally {
                connection.setAutoCommit(true);
            }
            response.sendRedirect(request.getContextPath() + "/phone-devices?success=" + assetCode);
            return;
        } else if ("status".equals(action)) {
            int id = Integer.parseInt(value(request, "id"));
            String status = value(request, "availability_status");
            if (!List.of("AVAILABLE", "ASSIGNED", "INACTIVE").contains(status)) {
                response.sendError(HttpServletResponse.SC_BAD_REQUEST, "Status peranti tidak sah.");
                return;
            }
            String assetCode = "";
            String model = "";
            String previousStatus = "";
            try (PreparedStatement statement = connection.prepareStatement(
                    "SELECT asset_code,device_model,availability_status FROM phone_devices WHERE id=?")) {
                statement.setInt(1, id);
                try (ResultSet result = statement.executeQuery()) {
                    if (!result.next()) {
                        response.sendError(HttpServletResponse.SC_NOT_FOUND);
                        return;
                    }
                    assetCode = result.getString("asset_code");
                    model = result.getString("device_model");
                    previousStatus = result.getString("availability_status");
                }
            }
            int updated;
            try (PreparedStatement statement = connection.prepareStatement(
                    "UPDATE phone_devices SET availability_status=? WHERE id=? AND availability_status<>'PENDING'")) {
                statement.setString(1, status);
                statement.setInt(2, id);
                updated = statement.executeUpdate();
            }
            if (updated == 0) {
                response.sendError(HttpServletResponse.SC_CONFLICT, "Status peranti tidak dapat diubah semasa permohonan sedang diproses.");
                return;
            }
            if (!status.equalsIgnoreCase(previousStatus)) {
                ActivityLogUtil.log(connection, request, "UPDATE_PHONE_DEVICE_STATUS",
                        "Mengubah status peranti " + assetCode + " (" + model + ") kepada " + status,
                        "PHONE_DEVICE", id);
            }
        } else {
            response.sendError(HttpServletResponse.SC_BAD_REQUEST);
            return;
        }
        response.sendRedirect(request.getContextPath() + "/phone-devices?success=1");
    }

    private String value(HttpServletRequest request, String key) {
        String value = request.getParameter(key);
        return value == null ? "" : value.trim();
    }
}
