package GUI;

import DataAccessObjects.ReleaseDao;

import javax.swing.*;
import javax.swing.table.DefaultTableModel;
import java.awt.*;
import java.math.BigDecimal;
import java.time.LocalDate;

/**
 * Report 4: Recorded Cash Releases by Assistance Stream, Purpose, and Method (Member 4).
 * One row per assistance stream, release purpose, and payment method, with the
 * cash-release count, distinct applications, distinct households, and total pesos.
 * Only actual cash entries contribute. in-kind releases are excluded.
 */
public class Report4Panel extends JPanel {

    private final ReleaseDao dao;

    private final JTextField from = new JTextField(LocalDate.now().withDayOfYear(1).toString(), 10);
    private final JTextField to = new JTextField(LocalDate.now().toString(), 10);
    private final JTextField minTotal = new JTextField("0", 6);
    private final JComboBox<UiHelper.Choice> stream, purpose, mode, barangay;

    private final JTextArea header = new JTextArea(6, 60);
    // columns returned by sp_report4_cash_releases
    private final DefaultTableModel model = UiHelper.tableModel("Assistance stream", "Purpose code",
            "Purpose", "Method code", "Payment method", "Cash releases", "Distinct applications",
            "Distinct households", "Total released (pesos)");
    private final JTable table = UiHelper.table(model);
    private final JLabel status = new JLabel(" ");

    public Report4Panel(ReleaseDao dao) throws Exception {
        super(new BorderLayout(8, 8));
        this.dao = dao;
        setBorder(BorderFactory.createEmptyBorder(10, 10, 10, 10));
        java.util.List<String[]> streams = new java.util.ArrayList<>();
        streams.add(new String[]{"HousingPlacement", "HousingPlacement"});
        streams.add(new String[]{"HomeRepair", "HomeRepair"});
        stream = UiHelper.combo(streams, true);
        purpose = UiHelper.combo(dao.purposes(), true);
        mode = UiHelper.combo(dao.payModes(), true);
        barangay = UiHelper.combo(dao.barangays(), true);

        JPanel params = new JPanel(new GridLayout(2, 1));
        params.setBorder(BorderFactory.createTitledBorder("Report parameters (dates yyyy-MM-dd, inclusive)"));
        JPanel row1 = new JPanel(new FlowLayout(FlowLayout.LEFT));
        JPanel row2 = new JPanel(new FlowLayout(FlowLayout.LEFT));
        row1.add(new JLabel("Released from")); row1.add(from);
        row1.add(new JLabel("to")); row1.add(to);
        row1.add(new JLabel("Stream")); row1.add(stream);
        row1.add(new JLabel("Purpose")); row1.add(purpose);
        row2.add(new JLabel("Payment method")); row2.add(mode);
        row2.add(new JLabel("Application-time barangay")); row2.add(barangay);
        row2.add(new JLabel("Minimum total pesos")); row2.add(minTotal);
        JButton run = new JButton("Run report");
        row2.add(run);
        params.add(row1); params.add(row2);
        run.addActionListener(e -> run());

        header.setEditable(false);
        header.setFont(new Font(Font.MONOSPACED, Font.PLAIN, 12));
        header.setBorder(BorderFactory.createEmptyBorder(6, 6, 6, 6));

        JPanel top = new JPanel(new BorderLayout(4, 4));
        top.add(params, BorderLayout.NORTH);
        top.add(header, BorderLayout.CENTER);
        add(top, BorderLayout.NORTH);
        add(new JScrollPane(table), BorderLayout.CENTER);
        add(status, BorderLayout.SOUTH);
        header.setText("Set the parameters and press Run report.");
    }

    private void run() {
        try {
            LocalDate f = UiHelper.date(this, from, "From date", true);
            LocalDate t = UiHelper.date(this, to, "To date", true);
            if (f.isAfter(t)) throw new UiHelper.InputException("The From date must be no later than the To date.");
            BigDecimal min;
            try {
                min = new BigDecimal(minTotal.getText().trim());
            } catch (NumberFormatException ex) {
                throw new UiHelper.InputException("Minimum total pesos must be a number, e.g. 5000.00.");
            }
            if (min.signum() < 0) throw new UiHelper.InputException("Minimum total pesos must be 0 or more.");

            ReleaseDao.ReportResult result = dao.report4(f, t, UiHelper.code(stream), UiHelper.code(purpose),
                    UiHelper.code(mode), UiHelper.code(barangay), min);
            UiHelper.fill(model, result.rows);

            // the procedure's own header, displayed as the report requires
            ReleaseDao.ReportHeader h = result.header;
            header.setText(String.join("\n",
                    nvl(h.title) + "     Owner: " + nvl(h.owner),
                    "Dates (inclusive): " + h.from + " to " + h.to
                            + "     Date basis: " + nvl(h.dateBasis),
                    "Filters: stream = " + nvl(h.stream)
                            + ", purpose = " + nvl(h.purpose)
                            + ", method = " + nvl(h.method)
                            + ", barangay = " + nvl(h.brgy),
                    "Applicable minimum: " + nvl(h.minimum) + " pesos (applied to each group's total)",
                    "Sorted by total pesos (highest first), then stream, purpose, and method."));
            status.setText(result.rows.isEmpty()
                    ? "No cash releases match these parameters. Try a wider date range, fewer filters, or a lower minimum."
                    : result.rows.size() + " group(s)");
        } catch (Exception ex) {
            UiHelper.error(this, ex);
        }
    }

    private static String nvl(Object s) { return s == null ? "-" : String.valueOf(s); }
}
