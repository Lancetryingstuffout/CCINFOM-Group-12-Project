package GUI;

import DataAccessObjects.HousingUnitDao;

import javax.swing.*;
import javax.swing.table.DefaultTableModel;
import java.awt.*;
import java.time.LocalDate;
import java.util.List;

/**
 * Report 2: Housing Unit Allocation Activity (Member 2).
 * One row per unit registered by the end date, with the number of allocations
 * whose allocation date falls in the inclusive date range. Units with no
 * activity show 0 unless the minimum removes them.
 */
public class Report2Panel extends JPanel {

    private final HousingUnitDao dao;

    private final JTextField from = new JTextField(LocalDate.now().withDayOfYear(1).toString(), 10);
    private final JTextField to = new JTextField(LocalDate.now().toString(), 10);
    private final JTextField unitNo = new JTextField(10);
    private final JTextField minCount = new JTextField("0", 4);
    private final JComboBox<UiHelper.Choice> project, type, allocState;

    private final JTextArea header = new JTextArea(6, 60);
    // columns returned by sp_report2_unit_allocation_activity
    private final DefaultTableModel model = UiHelper.tableModel("Unit", "Project code", "Project",
            "Unit type", "Current unit state", "Allocations", "Distinct applications",
            "Earliest allocation", "Latest allocation");
    private final JTable table = UiHelper.table(model);
    private final JLabel status = new JLabel(" ");

    public Report2Panel(HousingUnitDao dao) throws Exception {
        super(new BorderLayout(8, 8));
        this.dao = dao;
        setBorder(BorderFactory.createEmptyBorder(10, 10, 10, 10));
        project = UiHelper.combo(dao.projects(), true);
        type = UiHelper.combo(dao.unitTypes(), true);
        allocState = UiHelper.combo(dao.allocationStates(), true);

        JPanel params = new JPanel(new GridLayout(2, 1));
        params.setBorder(BorderFactory.createTitledBorder("Report parameters (dates yyyy-MM-dd, inclusive)"));
        JPanel row1 = new JPanel(new FlowLayout(FlowLayout.LEFT));
        JPanel row2 = new JPanel(new FlowLayout(FlowLayout.LEFT));
        row1.add(new JLabel("From")); row1.add(from);
        row1.add(new JLabel("To")); row1.add(to);
        row1.add(new JLabel("Unit")); row1.add(unitNo);
        row1.add(new JLabel("Project")); row1.add(project);
        row2.add(new JLabel("Unit type")); row2.add(type);
        row2.add(new JLabel("Allocation state")); row2.add(allocState);
        row2.add(new JLabel("Minimum allocations")); row2.add(minCount);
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
            Integer min = UiHelper.whole(minCount, "Minimum allocations", true);
            if (min < 0) throw new UiHelper.InputException("Minimum allocations must be 0 or more.");

            List<Object[]> rows = dao.report2(f, t, UiHelper.text(unitNo), UiHelper.code(project),
                    UiHelper.code(type), UiHelper.code(allocState), min);
            UiHelper.fill(model, rows);

            header.setText(String.join("\n",
                    "Report 2: Housing Unit Allocation Activity          Owner: Member 2 - Legaspi, Patrick",
                    "Dates (inclusive): " + f + " to " + t
                            + "     Date basis: allocation date (ALLOCDT); units registered by " + t,
                    "Filters: unit = " + orAll(UiHelper.text(unitNo))
                            + ", project = " + project.getSelectedItem()
                            + ", unit type = " + type.getSelectedItem()
                            + ", allocation state = " + allocState.getSelectedItem(),
                    "Minimum allocation count: " + min,
                    "Sorted by allocation count (highest first), then unit reference."));
            status.setText(rows.isEmpty()
                    ? "No units match these parameters. Try a wider date range, fewer filters, or a lower minimum."
                    : rows.size() + " unit(s)");
        } catch (Exception ex) {
            UiHelper.error(this, ex);
        }
    }

    private static String orAll(String s) { return s == null ? "(any)" : s; }
}
