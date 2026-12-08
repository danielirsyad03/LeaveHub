package com.leavehub;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.List;

/** Keeps phone device availability in sync with approved application periods. */
public final class PhoneDeviceAvailabilityUtil {
    private PhoneDeviceAvailabilityUtil() {
    }

    public static void releaseExpiredAssignments(Connection con) throws SQLException {
        boolean manageTransaction = con.getAutoCommit();
        if (manageTransaction) con.setAutoCommit(false);
        try {
            String candidatesSql = """
                    SELECT d.id, d.asset_code, d.device_model
                    FROM phone_devices d
                    WHERE d.availability_status = 'ASSIGNED'
                      AND EXISTS (
                          SELECT 1 FROM phone_applications expired
                          WHERE expired.device_id = d.id
                            AND expired.status = 'APPROVED'
                            AND expired.end_date < CURDATE()
                      )
                      AND NOT EXISTS (
                          SELECT 1 FROM phone_applications current_app
                          WHERE current_app.device_id = d.id
                            AND (current_app.status = 'PENDING'
                                 OR (current_app.status = 'APPROVED'
                                     AND current_app.end_date >= CURDATE()))
                      )
                    FOR UPDATE
                    """;
            List<ExpiredDevice> expiredDevices = new ArrayList<>();
            try (PreparedStatement ps = con.prepareStatement(candidatesSql);
                 ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    expiredDevices.add(new ExpiredDevice(
                            rs.getInt("id"), rs.getString("asset_code"), rs.getString("device_model")));
                }
            }

            String releaseSql = """
                    UPDATE phone_devices d
                    SET availability_status = 'AVAILABLE'
                    WHERE d.id = ?
                      AND d.availability_status = 'ASSIGNED'
                      AND EXISTS (
                          SELECT 1 FROM phone_applications expired
                          WHERE expired.device_id = d.id
                            AND expired.status = 'APPROVED'
                            AND expired.end_date < CURDATE()
                      )
                      AND NOT EXISTS (
                          SELECT 1 FROM phone_applications current_app
                          WHERE current_app.device_id = d.id
                            AND (current_app.status = 'PENDING'
                                 OR (current_app.status = 'APPROVED'
                                     AND current_app.end_date >= CURDATE()))
                      )
                    """;
            try (PreparedStatement ps = con.prepareStatement(releaseSql)) {
                for (ExpiredDevice device : expiredDevices) {
                    ps.setInt(1, device.id);
                    if (ps.executeUpdate() == 1) {
                        ActivityLogUtil.log(con, null, "Sistem", "SYSTEM",
                                "AUTO_RELEASE_PHONE_DEVICE",
                                "Peranti " + device.assetCode + " (" + device.model
                                        + ") tersedia semula selepas tempoh permohonan tamat.",
                                "PHONE_DEVICE", device.id, null);
                    }
                }
            }
            if (manageTransaction) con.commit();
        } catch (SQLException e) {
            if (manageTransaction) con.rollback();
            throw e;
        } finally {
            if (manageTransaction) con.setAutoCommit(true);
        }
    }

    private static final class ExpiredDevice {
        private final int id;
        private final String assetCode;
        private final String model;

        private ExpiredDevice(int id, String assetCode, String model) {
            this.id = id;
            this.assetCode = assetCode == null ? "Telefon pintar" : assetCode;
            this.model = model == null ? "" : model;
        }
    }
}
