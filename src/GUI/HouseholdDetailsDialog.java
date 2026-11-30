package GUI;

import java.awt.BorderLayout;
import java.awt.FlowLayout;
import java.awt.GridLayout;
import java.awt.Window;
import java.util.List;
import javax.swing.*;
import javax.swing.table.DefaultTableModel;
import DataAccessObjects.HouseholdDao.Application;
import DataAccessObjects.HouseholdDao.Household;

/** Read-only window: one household and its applications. */
public class HouseholdDetailsDialog extends JDialog {

    public HouseholdDetailsDialog(Window owner, Household h, List<Application> applications) {
        super(owner, "Household " + h.hhNo(), ModalityType.APPLICATION_MODAL);

        // Top: two columns (label, value)
        JPanel details = new JPanel(new GridLayout(0, 2, 8, 6));
        details.setBorder(BorderFactory.createTitledBorder("Household details"));
        addRow(details, "Reference", h.hhNo());
        addRow(details, "Family name", h.repLast());
        addRow(details, "Given name", h.repFirst());
        addRow(details, "Address", h.address());
        addRow(details, "Barangay", h.brgyCode() + " - " + h.brgyName());
        addRow(details, "Household size", String.valueOf(h.size()));
        addRow(details, "Income (PHP)",
                h.income() == null ? "Unknown" : h.income().toPlainString());
        addRow(details, "Income date",
                h.incomeDate() == null ? "" : h.incomeDate().toString());
        addRow(details, "Phone", h.phone() == null ? "Not provided" : h.phone());
        addRow(details, "Registered", h.regDate().toString());

        // Middle: applications table
        DefaultTableModel model = UiHelper.tableModel(
                "Application", "Date", "Assistance type", "Status", "Decision date");
        for (Application a : applications) {
            model.addRow(new Object[] {
                    a.appNo(), a.appDate(), a.aidType(), a.status(),
                    a.decisionDate()});
        }

        JPanel history = new JPanel(new BorderLayout(4, 4));
        history.setBorder(BorderFactory.createTitledBorder("Applications"));
        history.add(new JScrollPane(UiHelper.table(model)), BorderLayout.CENTER);
        history.add(new JLabel(applications.isEmpty()
                ? "This household has no applications."
                : applications.size() + " application(s)."), BorderLayout.SOUTH);

        // Bottom: close button
        JButton closeButton = new JButton("Close");
        closeButton.addActionListener(e -> dispose());
        JPanel bottom = new JPanel(new FlowLayout(FlowLayout.RIGHT));
        bottom.add(closeButton);

        JPanel content = new JPanel(new BorderLayout(8, 8));
        content.setBorder(BorderFactory.createEmptyBorder(10, 10, 10, 10));
        content.add(details, BorderLayout.NORTH);
        content.add(history, BorderLayout.CENTER);
        content.add(bottom, BorderLayout.SOUTH);

        setContentPane(content);
        setSize(650, 560);
        setLocationRelativeTo(owner);
    }

    private void addRow(JPanel panel, String label, String value) {
        panel.add(new JLabel(label + ":"));
        panel.add(new JLabel(value));
    }
}
