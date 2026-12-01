package GUI;

import DataAccessObjects.ApplicationDao;

import javax.swing.*;
import javax.swing.table.DefaultTableModel;
import java.awt.*;
import java.time.LocalDate;
import java.util.List;

/** Member 3: Report 3, Applications by Locality, Assistance Stream, and State. */
public class Report3Panel extends JPanel {

    private final ApplicationDao dao;

    private final JTextField from = new JTextField(9);
    private final JTextField to = new JTextField(9);
    private final JTextField minimum = new JTextField(5);
    private final JComboBox<UiHelper.Choice> barangay, stream, state;

    private final DefaultTableModel model = UiHelper.tableModel("Barangay code", "Barangay",
            "Stream", "State", "Applications", "Distinct households");
    private final JTable table = UiHelper.table(model);
    private final JLabel header = new JLabel(" ");
    private final JLabel message = new JLabel(" ");

    public Report3Panel(ApplicationDao dao) throws Exception {
        this.dao = dao;

        barangay = UiHelper.combo(dao.barangays(), true);
        stream   = UiHelper.combo(dao.streams(), true);
        state    = UiHelper.combo(dao.applicationStates(), true);

        LocalDate today = LocalDate.now();
        from.setText(today.withDayOfYear(1).toString());
        to.setText(today.toString());
        minimum.setText("0");

        setLayout(new BorderLayout(8, 8));
        setBorder(BorderFactory.createEmptyBorder(8, 8, 8, 8));

        // ---- inputs ----
        JButton run = new JButton("Run report");
        JPanel row1 = new JPanel(new FlowLayout(FlowLayout.LEFT, 6, 2));
        row1.add(new JLabel("Application date from (yyyy-MM-dd)"));
        row1.add(from);
        row1.add(new JLabel("to"));
        row1.add(to);
        row1.add(new JLabel("Minimum applications per group"));
        row1.add(minimum);
        JPanel row2 = new JPanel(new FlowLayout(FlowLayout.LEFT, 6, 2));
        row2.add(new JLabel("Barangay"));
        row2.add(barangay);
        row2.add(new JLabel("Stream"));
        row2.add(stream);
        row2.add(new JLabel("State"));
        row2.add(state);
        row2.add(run);

        JPanel inputs = new JPanel(new GridLayout(2, 1));
        inputs.setBorder(BorderFactory.createTitledBorder(
                "Report 3: Applications by Locality, Assistance Stream, and State  |  Member 3 - Jaramillo, Keionna"));
        inputs.add(row1);
        inputs.add(row2);

        header.setBorder(BorderFactory.createEmptyBorder(4, 6, 4, 6));
        JPanel north = new JPanel(new BorderLayout());
        north.add(inputs, BorderLayout.NORTH);
        north.add(header, BorderLayout.SOUTH);
        add(north, BorderLayout.NORTH);

        add(new JScrollPane(table), BorderLayout.CENTER);

        JLabel note = new JLabel("<html><i>Each application is counted once, whatever allocations or releases "
                + "later depend on it. States shown are current states, not a rebuilt history. "
                + "Distinct household counts in different rows must not be added together.</i></html>");
        JPanel south = new JPanel(new BorderLayout());
        south.add(message, BorderLayout.NORTH);
        south.add(note, BorderLayout.SOUTH);
        add(south, BorderLayout.SOUTH);

        run.addActionListener(e -> run());
        for (JTextField f : new JTextField[] {from, to, minimum}) {
            f.addActionListener(e -> run());
        }
    }

    private void run() {
        try {
            LocalDate d1 = UiHelper.date(this, from, "From date", true);
            LocalDate d2 = UiHelper.date(this, to, "To date", true);
            if (d1.isAfter(d2)) {
                throw new UiHelper.InputException("The first date must be no later than the last date.");
            }
            Integer min = UiHelper.whole(minimum, "Minimum count", false);
            if (min == null) min = 0;
            if (min < 0) {
                throw new UiHelper.InputException("The minimum must be a whole number of 0 or more.");
            }

            List<Object[]> rows = dao.report3(d1, d2, UiHelper.code(barangay),
                    UiHelper.code(stream), UiHelper.code(state), min);
            UiHelper.fill(model, rows);

            header.setText("<html><b>Report 3: Applications by Locality, Assistance Stream, and State</b>"
                    + " &nbsp;|&nbsp; Owner: Member 3"
                    + "<br>Period: " + d1 + " to " + d2 + " (inclusive)"
                    + " &nbsp;|&nbsp; Date basis: application date"
                    + "<br>Filters: barangay = " + label(barangay)
                    + ", stream = " + label(stream)
                    + ", state = " + label(state)
                    + " &nbsp;|&nbsp; Minimum applications per group: " + min + "</html>");

            if (rows.isEmpty()) {
                message.setText("No applications were received in this period with these filters. "
                        + "Try a wider period or press Run report with filters set to (any).");
            } else {
                message.setText(rows.size() + " group(s). Largest first.");
            }
        } catch (Exception ex) {
            UiHelper.error(this, ex);
        }
    }

    /** Shows "all" for an unrestricted selection. */
    private static String label(JComboBox<UiHelper.Choice> box) {
        return UiHelper.code(box) == null ? "all" : String.valueOf(box.getSelectedItem());
    }
}