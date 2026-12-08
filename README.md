# LeaveHub

LeaveHub is a Java web application for staff management and corporate leave administration at Permodalan Kedah Berhad (PKB).

## Technology stack

- Java 17
- JSP and Jakarta Servlet 6.0
- Apache Tomcat 10.1
- MySQL Connector/J 9.0.0
- MySQL 8+
- Maven
- Eclipse IDE for Enterprise Java and Web Developers
- HTML, CSS, JavaScript, and Bootstrap

## Main modules

- Staff accounts, employee records, and departments
- Leave applications, balances, approvals, calendar, and history
- Attendance check-in/check-out, records, and administration
- Medical and dental benefits and claims
- Inventory, requests, returns, and transactions
- Company announcements, events, and vehicle management
- HR/HOD administration, notifications, and activity logs

## Requirements

Install JDK 17 or newer, Eclipse IDE for Enterprise Java and Web Developers, Apache Tomcat 10.1+, MySQL 8+, and Maven support (usually included through Eclipse m2e).

## Database setup

1. Start MySQL Server.
2. Create a database named `leavehub` if it does not already exist.
3. In MySQL Workbench or phpMyAdmin, select the `leavehub` database and import `database/schema.sql`.
4. The checked-in schema file creates the database structure only; it contains no starter account records. Restore an authorized database backup or provision accounts through your established administration process.

### Updating an existing database

If LeaveHub is already running with existing data, apply the SQL migrations in `database/migrations/` to the `leavehub` database in date order. `20261208_phone_applications.sql` creates the application table; `20261209_phone_device_catalog.sql` adds the admin-managed device catalogue and its application link. HR can then register the PKB phone under **Pengurusan Telefon Pintar**. Staff select an available model; its serial number and IMEI are maintained by HR.

## Database connection

The connection is configured in `src/main/java/com/leavehub/DBConnection.java`. By default, the app connects to `jdbc:mysql://localhost:3306/leavehub` as `root` with an empty password.

You can override the defaults with environment variables:

- `LEAVEHUB_DB_URL`
- `LEAVEHUB_DB_USER`
- `LEAVEHUB_DB_PASSWORD`

Set credentials appropriate to your MySQL installation. Do not use development credentials in production.

## Import into Eclipse

1. Open **File → Import → Maven → Existing Maven Projects**.
2. Select the LeaveHub project folder and finish the import.
3. If required, right-click the project and choose **Maven → Update Project** to resolve dependencies.

## Run with Tomcat

1. In Eclipse, add your Tomcat 10.1 installation under **Window → Preferences → Server → Runtime Environments**.
2. Right-click the project and choose **Run As → Run on Server**.
3. Select Tomcat 10.1.
4. Open [http://localhost:8080/LeaveHub/](http://localhost:8080/LeaveHub/).

## Security

This project is a work in progress. Before production use, review authentication and authorization across all endpoints, use HTTPS and secure session settings, add CSRF protection, validate inputs, store uploads safely, use strong password hashing such as BCrypt or Argon2, and maintain audit logs and backups. Do not use demo credentials in production.

Developed for **Permodalan Kedah Berhad (PKB)**.
