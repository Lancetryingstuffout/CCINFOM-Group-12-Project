package DataAccessObjects;

import java.math.BigDecimal;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;

public class ApplicationDao {

    /** The two assistance streams (saved exactly as these labels). */
    public static final String PLACEMENT = "HousingPlacement";
    public static final String REPAIR = "HomeRepair";

    /** One application, as the edit window uses it. */
    public static class Application {
        public String appNo, hhNo, repLast, repFrst, aidType, statCode, statName;
        public LocalDate appDate, decDate;
        public int hhSize;
        public BigDecimal income;      // null = unknown
        public LocalDate incDate;      // null when income is unknown
        public String brgyCode, brgyName;
        // placement-only details (blank for repair)
        public String fromAddr;
        public LocalDate needBy;
        // repair-only details (blank for placement)
        public String propRef, workDesc;
    }

    /** The current household profile, used to fill the snapshot when creating. */
    public static class Household {
        public String hhNo, repLast, repFrst, brgyCode;
        public int hhSize;
        public BigDecimal income;
        public LocalDate incDate, regDate;
    }

    private final Connection con;

    public ApplicationDao(Connection con) {
        this.con = con;
    }

    // ---- dropdown choices: {code, name} ----

    public List<String[]> barangays() throws SQLException {
        return pairs("SELECT brgycode, brgyname FROM barangays ORDER BY brgyname");
    }

    public List<String[]> applicationStates() throws SQLException {
        return pairs("SELECT statcode, statname FROM appstats WHERE active = 1 ORDER BY statname");
    }

    /** The two streams as {label, label}. */
    public List<String[]> streams() {
        List<String[]> out = new ArrayList<>();
        out.add(new String[] {PLACEMENT, PLACEMENT});
        out.add(new String[] {REPAIR, REPAIR});
        return out;
    }

    // ---- households (read only, for choosing who applies) ----

    /** Blank keyword lists every household. Uses Member 1's search procedure. */
    public List<Object[]> searchHouseholds(String keyword) throws SQLException {
        return rows("CALL sp_household_search(?)", keyword);
    }

    /** Null if the household does not exist. */
    public Household readHousehold(String hhNo) throws SQLException {
        try (PreparedStatement ps = prepare(
                "SELECT hh_no, rep_last, rep_frst, brgycode, hhsize, income, incdate, regdate "
                        + "FROM households WHERE hh_no = ?", hhNo);
             ResultSet rs = ps.executeQuery()) {
            if (!rs.next()) {
                return null;
            }
            Household h = new Household();
            h.hhNo = rs.getString("hh_no");
            h.repLast = rs.getString("rep_last");
            h.repFrst = rs.getString("rep_frst");
            h.brgyCode = rs.getString("brgycode");
            h.hhSize = rs.getInt("hhsize");
            h.income = rs.getBigDecimal("income");
            h.incDate = date(rs.getString("incdate"));
            h.regDate = date(rs.getString("regdate"));
            return h;
        }
    }

    // ---- applications ----

    /** dateBasis is "APP" (application date) or "DEC" (decision date). */
    public List<Object[]> searchApplications(String appNo, String hhNo, String repName,
                                             String dateBasis, LocalDate from, LocalDate to,
                                             String stream, String barangay, String state) throws SQLException {
        return rows("CALL sp_application_search(?, ?, ?, ?, ?, ?, ?, ?, ?)",
                appNo, hhNo, repName, dateBasis, text(from), text(to), stream, barangay, state);
    }

    /** Null if the application no longer exists. */
    public Application readApplication(String appNo) throws SQLException {
        try (PreparedStatement ps = prepare("CALL sp_application_read(?)", appNo)) {
            ps.execute();
            try (ResultSet rs = ps.getResultSet()) {
                if (!rs.next()) {
                    return null;
                }
                Application a = new Application();
                a.appNo = rs.getString("app_no");
                a.hhNo = rs.getString("hh_no");
                a.repLast = rs.getString("rep_last");
                a.repFrst = rs.getString("rep_frst");
                a.appDate = date(rs.getString("appdate"));
                a.aidType = rs.getString("aidtype");
                a.statCode = rs.getString("statcode");
                a.statName = rs.getString("statname");
                a.decDate = date(rs.getString("decdate"));
                a.hhSize = rs.getInt("hhsize");
                a.income = rs.getBigDecimal("income");
                a.incDate = date(rs.getString("incdate"));
                a.brgyCode = rs.getString("brgycode");
                a.brgyName = rs.getString("brgyname");
                a.fromAddr = rs.getString("fromaddr");
                a.needBy = date(rs.getString("needby"));
                a.propRef = rs.getString("propref");
                a.workDesc = rs.getString("workdesc");
                return a;
            }
        }
    }

    /** Linked allocations (view only). */
    public List<Object[]> readAllocations(String appNo) throws SQLException {
        return readResult(appNo, 1);
    }

    /** Linked releases (view only). */
    public List<Object[]> readReleases(String appNo) throws SQLException {
        return readResult(appNo, 2);
    }

    /**
     * Saves the application (state Submitted) and its stream details together.
     * Leave appNo blank to have the next number issued. Returns the saved number.
     */
    public String createApplication(Application a) throws SQLException {
        try (PreparedStatement ps = prepare(
                "CALL sp_application_create(?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)",
                a.appNo, a.hhNo, text(a.appDate), a.aidType, a.hhSize,
                a.income, text(a.incDate), a.brgyCode,
                a.fromAddr, text(a.needBy), a.propRef, a.workDesc)) {
            boolean hasResult = ps.execute();
            while (true) {
                if (hasResult) {
                    try (ResultSet rs = ps.getResultSet()) {
                        if (rs.next()) {
                            return rs.getString(1);
                        }
                    }
                } else if (ps.getUpdateCount() == -1) {
                    break;
                }
                hasResult = ps.getMoreResults();
            }
        }
        return a.appNo;
    }

    /** Corrects application-time facts and stream details. old = the values loaded. */
    public void updateApplication(Application old, Application a) throws SQLException {
        run("CALL sp_application_update(?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)",
                old.appNo,
                text(a.appDate), a.hhSize, a.income, text(a.incDate), a.brgyCode,
                a.fromAddr, text(a.needBy), a.propRef, a.workDesc,
                text(old.appDate), old.hhSize, old.income, text(old.incDate), old.brgyCode,
                old.fromAddr, text(old.needBy), old.propRef, old.workDesc);
    }

    /** Changes the state; Approved and Rejected need a decision date. */
    public void decide(String appNo, String newStat, LocalDate decDate,
                       String oldStat, LocalDate oldDecDate) throws SQLException {
        run("CALL sp_application_decide(?, ?, ?, ?, ?)",
                appNo, newStat, text(decDate), oldStat, text(oldDecDate));
    }

    /** Only for an application entered in error with nothing depending on it. */
    public void deleteApplication(String appNo, boolean confirmed) throws SQLException {
        run("CALL sp_application_delete(?, ?)", appNo, confirmed);
    }

    // ---- Report 3 ----

    public List<Object[]> report3(LocalDate from, LocalDate to, String barangay, String stream,
                                  String state, int minimum) throws SQLException {
        return rows("CALL sp_report3_applications_by_locality(?, ?, ?, ?, ?, ?)",
                text(from), text(to), barangay, stream, state, minimum);
    }

    /** The message shown to the user for a database error. */
    public static String userMessage(SQLException e) {
        switch (e.getErrorCode()) {
            case 1370, 1142:
                return "Your database account is not allowed to do this.\n"
                        + "Only a supervisor can delete records.";
            case 1213:
                return "Another user was saving at the same time. Please try again.";
            case 1452:
                return "A selected code is not recognized. Reload the window and choose again.";
            case 3819:
                return "A value breaks a database rule (check sizes and dates).\n"
                        + e.getMessage();
            default:
                return e.getMessage();
        }
    }

    // ---- helpers ----

    /** Result set number 0 = application, 1 = allocations, 2 = releases. */
    private List<Object[]> readResult(String appNo, int index) throws SQLException {
        try (PreparedStatement ps = prepare("CALL sp_application_read(?)", appNo)) {
            ps.execute();
            for (int i = 0; i < index; i++) {
                if (!ps.getMoreResults()) {
                    return new ArrayList<>();
                }
            }
            try (ResultSet rs = ps.getResultSet()) {
                return read(rs);
            }
        }
    }

    private PreparedStatement prepare(String sql, Object... values) throws SQLException {
        PreparedStatement ps = con.prepareStatement(sql);
        for (int i = 0; i < values.length; i++) {
            ps.setObject(i + 1, values[i]);
        }
        return ps;
    }

    private void run(String sql, Object... values) throws SQLException {
        try (PreparedStatement ps = prepare(sql, values)) {
            ps.execute();
        }
    }

    private List<Object[]> rows(String sql, Object... values) throws SQLException {
        try (PreparedStatement ps = prepare(sql, values);
             ResultSet rs = ps.executeQuery()) {
            return read(rs);
        }
    }

    private List<String[]> pairs(String sql) throws SQLException {
        List<String[]> out = new ArrayList<>();
        for (Object[] r : rows(sql)) {
            out.add(new String[] {String.valueOf(r[0]), String.valueOf(r[1])});
        }
        return out;
    }

    private static List<Object[]> read(ResultSet rs) throws SQLException {
        List<Object[]> out = new ArrayList<>();
        int columns = rs.getMetaData().getColumnCount();
        while (rs.next()) {
            Object[] row = new Object[columns];
            for (int i = 0; i < columns; i++) {
                row[i] = rs.getObject(i + 1);
            }
            out.add(row);
        }
        return out;
    }

    private static String text(LocalDate date) {
        return date == null ? null : date.toString();
    }

    private static LocalDate date(String value) {
        return value == null ? null : LocalDate.parse(value);
    }
}