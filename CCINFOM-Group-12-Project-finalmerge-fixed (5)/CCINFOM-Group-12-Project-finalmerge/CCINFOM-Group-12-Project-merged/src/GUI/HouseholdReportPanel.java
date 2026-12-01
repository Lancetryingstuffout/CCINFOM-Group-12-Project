package GUI;

import DataAccessObjects.HouseholdDao;
import DataAccessObjects.HouseholdDao.Participation;
import java.awt.BorderLayout;
import java.awt.GridLayout;
import java.sql.SQLException;
import java.time.LocalDate;
import java.util.List;
import javax.swing.*;
import javax.swing.table.DefaultTableModel;

/** Screen for Report 1. Owner: Member 1. */
public class HouseholdReportPanel extends JPanel {
    private final HouseholdReport report;

    // The starting dates cover the old records up to today; change them as needed
    private final JTextField startField = new JTextField("2024-11-01");
    private final JTextField endField = new JTextField(LocalDate.now().toString());
    private final JTextField hhField = new JTextField();
    private final JTextField lastField = new JTextField();
    private JComboBox<UiHelper.Choice> barangayBox;
    private final JComboBox<UiHelper.Choice> streamBox = UiHelper.combo(List.of(
            new String[] {"HousingPlacement", "HousingPlacement"},
            new String[] {"HomeRepair", "HomeRepair"}), true);
    private final JTextField minimumField = new JTextField("0");

    private final JTextArea header = new JTextArea();
    private final JLabel status = new JLabel("Set the filters, then click Generate.");
    private final DefaultTableModel model = UiHelper.tableModel(
            "Reference", "Family name", "Given name", "Barangay code",
            "Barangay name", "Applications", "Assistance types");

    public HouseholdReportPanel(HouseholdDao dao) throws SQLException {
        super(new BorderLayout(8, 8));
        report = new HouseholdReport(dao);
        barangayBox = UiHelper.combo(report.findBarangays(), true);
        setBorder(BorderFactory.createEmptyBorder(10, 10, 10, 10));

        // Filters: label above each input, four per row
        JPanel filters = new JPanel(new GridLayout(0, 4, 10, 4));
        filters.add(new JLabel("Start date (YYYY-MM-DD) *"));
        filters.add(new JLabel("End date (YYYY-MM-DD) *"));
        filters.add(new JLabel("Household reference"));
        filters.add(new JLabel("Family name"));
        filters.add(startField);
        filters.add(endField);
        filters.add(hhField);
        filters.add(lastField);
        filters.add(new JLabel("Current barangay"));
        filters.add(new JLabel("Assistance type"));
        filters.add(new JLabel("Minimum application count *"));
        filters.add(new JLabel());
        filters.add(barangayBox);
        filters.add(streamBox);
        filters.add(minimumField);
        JButton generateButton = new JButton("Generate");
        filters.add(generateButton);

        header.setEditable(false);
        header.setOpaque(false);
        header.setFont(status.getFont());

        JPanel top = new JPanel(new BorderLayout(8, 8));
        top.add(filters, BorderLayout.NORTH);
        top.add(header, BorderLayout.CENTER);

        add(top, BorderLayout.NORTH);
        add(new JScrollPane(UiHelper.table(model)), BorderLayout.CENTER);
        add(status, BorderLayout.SOUTH);

        generateButton.addActionListener(e -> generate());
    }

    private void generate() {
        // Clear old results so they are never mistaken for the new filters
        model.setRowCount(0);
        header.setText("");

        try {
            HouseholdReport.Result result = report.generate(
                    startField.getText(), endField.getText(), hhField.getText(),
                    lastField.getText(), UiHelper.code(barangayBox),
                    String.valueOf(barangayBox.getSelectedItem()),
                    UiHelper.code(streamBox), minimumField.getText());

            header.setText(result.header());
            int applications = 0;
            for (Participation row : result.rows()) {
                model.addRow(new Object[] {
                        row.hhNo(), row.repLast(), row.repFirst(), row.brgyCode(),
                        row.brgyName(), row.applicationCount(), row.streamCount()});
                applications += row.applicationCount();
            }
            status.setText(result.rows().isEmpty()
                    ? "No households match. Check the end date and filters, "
                      + "or lower the minimum."
                    : result.rows().size() + " household(s), "
                      + applications + " application(s).");
        } catch (IllegalArgumentException | SQLException ex) {
            status.setText("Report not generated.");
            UiHelper.error(this, ex);
        }
    }
}
