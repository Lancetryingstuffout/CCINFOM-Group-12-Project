package DataAccessObjects;

import java.math.BigDecimal;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;

public class ReleaseDao {

    /** One release, as the edit window uses it. */
    public static class Release {
        public String relNo, appNo, purpCode, relType, remarks;
        public LocalDate relDate;
        // applicable detail values (the other pair stays null)
        public BigDecimal amount;
        public String modeCode, payRef;
        public String itemCode;
        public BigDecimal qty;
    }

    private final Connection con;

    public ReleaseDao(Connection con) {
        this.con = con;
    }

    // ---- dropdown choices: {code, name} ----

    /** Approved applications that can receive a release. Columns: app_no, hh_no, representative, aidtype, decdate, state. */
    public List<Object[]> eligibleApplications(String keyword) throws SQLException {
        return rows("CALL sp_release_applications(?)", keyword);
    }

    public List<String[]> purposes() throws SQLException {
        return pairs("SELECT purpcode, purpname FROM purposes WHERE active = 1 ORDER BY purpname");
    }

    public List<String[]> payModes() throws SQLException {
        return pairs("SELECT modecode, modename FROM paymodes WHERE active = 1 ORDER BY modename");
    }

    /** Barangays for the Report 4 filter (matched against the application-time barangay). */
    public List<String[]> barangays() throws SQLException {
        return pairs("SELECT brgycode, brgyname FROM barangays ORDER BY brgyname");
    }

    /** Item catalog for in-kind releases. Columns: itemcode, itemname, measure. */
    public List<Object[]> items(String keyword) throws SQLException {
        return rows("CALL sp_release_items(?)", keyword);
    }

    // ---- releases ----

    public List<Object[]> searchReleases(String relNo, String appNo, String hhNo,
                                         LocalDate from, LocalDate to, String purpCode, String relType,
                                         String modeCode, String payRef, String itemCode) throws SQLException {
        return rows("CALL sp_release_search(?, ?, ?, ?, ?, ?, ?, ?, ?, ?)",
                relNo, appNo, hhNo, text(from), text(to), purpCode, relType, modeCode, payRef, itemCode);
    }

    /** Null if the release no longer exists. */
    public Release readRelease(String relNo) throws SQLException {
        try (PreparedStatement ps = prepare("CALL sp_release_read(?)", relNo)) {
            ps.execute();
            Release r = null;
            try (ResultSet rs = ps.getResultSet()) {              // result set 1: the release
                if (rs.next()) {
                    r = new Release();
                    r.relNo = rs.getString("rel_no");
                    r.appNo = rs.getString("app_no");
                    r.relDate = LocalDate.parse(rs.getString("reldate"));
                    r.purpCode = rs.getString("purpcode");
                    r.relType = rs.getString("reltype");
                    r.remarks = rs.getString("remarks");
                }
            }
            if (r == null) return null;
            if (ps.getMoreResults()) {                            // result set 2: cash details
                try (ResultSet rs = ps.getResultSet()) {
                    if (rs.next()) {
                        r.amount = rs.getBigDecimal("amount");
                        r.modeCode = rs.getString("modecode");
                        r.payRef = rs.getString("payref");
                    }
                }
            }
            if (ps.getMoreResults()) {                            // result set 3: item details
                try (ResultSet rs = ps.getResultSet()) {
                    if (rs.next()) {
                        r.itemCode = rs.getString("itemcode");
                        r.qty = rs.getBigDecimal("qty");
                    }
                }
            }
            return r;
        }
    }

    public void createCashRelease(Release r) throws SQLException {
        run("CALL sp_release_create_cash(?, ?, ?, ?, ?, ?, ?, ?)",
                r.relNo, r.appNo, text(r.relDate), r.purpCode, r.amount, r.modeCode, r.payRef, r.remarks);
    }

    public void createInkindRelease(Release r) throws SQLException {
        run("CALL sp_release_create_inkind(?, ?, ?, ?, ?, ?, ?)",
                r.relNo, r.appNo, text(r.relDate), r.purpCode, r.itemCode, r.qty, r.remarks);
    }

    public void correctRelease(Release old, Release r) throws SQLException {
        run("CALL sp_release_correct(?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)",
                r.relNo,
                text(r.relDate), r.purpCode, r.remarks,
                r.amount, r.modeCode, r.payRef, r.qty,
                text(old.relDate), old.purpCode, old.remarks,
                old.amount, old.modeCode, old.payRef, old.qty);
    }

    public void deleteErroneousRelease(String relNo, boolean confirmed) throws SQLException {
        run("CALL sp_release_delete_erroneous(?, ?)", relNo, confirmed);
    }

    // ---- Report 4 ----

    /** The header line the report window must display. */
    public static class ReportHeader {
        public String title, owner, dateBasis, stream, purpose, method, brgy;
        public LocalDate from, to;
        public BigDecimal minimum;
    }

    /** Runs the report; the procedure returns its header first, then the data rows. */
    public ReportResult report4(LocalDate from, LocalDate to, String aidType, String purpCode,
                                String modeCode, String brgyCode, BigDecimal minTotal) throws SQLException {
        try (PreparedStatement ps = prepare("CALL sp_report4_cash_releases(?, ?, ?, ?, ?, ?, ?)",
                text(from), text(to), aidType, purpCode, modeCode, brgyCode, minTotal)) {
            ps.execute();

            ReportHeader h = new ReportHeader();
            try (ResultSet rs = ps.getResultSet()) {              // result set 1: header
                if (rs.next()) {
                    h.title = rs.getString("title");
                    h.owner = rs.getString("member_owner");
                    h.from = LocalDate.parse(rs.getString("date_from"));
                    h.to = LocalDate.parse(rs.getString("date_to"));
                    h.dateBasis = rs.getString("date_basis");
                    h.stream = rs.getString("filter_stream");
                    h.purpose = rs.getString("filter_purpose");
                    h.method = rs.getString("filter_method");
                    h.brgy = rs.getString("filter_brgy");
                    h.minimum = rs.getBigDecimal("applicable_minimum_pesos");
                }
            }
            List<Object[]> data = new ArrayList<>();
            if (ps.getMoreResults()) {                            // result set 2: data rows
                try (ResultSet rs = ps.getResultSet()) {
                    data = read(rs);
                }
            }
            return new ReportResult(h, data);
        }
    }

    /** Header plus rows together, so the window can show both. */
    public static class ReportResult {
        public final ReportHeader header;
        public final List<Object[]> rows;
        public ReportResult(ReportHeader header, List<Object[]> rows) {
            this.header = header;
            this.rows = rows;
        }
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
                return "A value breaks a database rule (check amounts, quantities and dates).\n"
                        + e.getMessage();
            default:
                return e.getMessage();
        }
    }

    // ---- helpers ----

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
}
