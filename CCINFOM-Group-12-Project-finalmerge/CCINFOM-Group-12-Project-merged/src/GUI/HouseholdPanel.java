package GUI;

import DataAccessObjects.HouseholdDao;
import DataAccessObjects.HouseholdDao.Details;
import DataAccessObjects.HouseholdDao.Household;
import java.awt.BorderLayout;
import java.awt.FlowLayout;
import java.awt.event.MouseAdapter;
import java.awt.event.MouseEvent;
import java.sql.SQLException;
import java.util.List;
import javax.swing.*;
import javax.swing.table.DefaultTableModel;

/** Household list screen, shown as a tab in Member1Frame. */
public class HouseholdPanel extends JPanel {
    private final HouseholdService service;
    private final JTextField searchField = new JTextField(25);
    private final JLabel status = new JLabel(" ");
    private final DefaultTableModel model = UiHelper.tableModel(
            "Reference", "Family name", "Given name", "Address", "Barangay",
            "Size", "Income (PHP)", "Income date", "Registered");
    private final JTable table = UiHelper.table(model);

    public HouseholdPanel(HouseholdDao dao) {
        super(new BorderLayout(8, 8));
        service = new HouseholdService(dao);
        setBorder(BorderFactory.createEmptyBorder(10, 10, 10, 10));

        JButton searchButton = new JButton("Search");
        JButton showAllButton = new JButton("Show all");
        JButton viewButton = new JButton("View details");
        JButton addButton = new JButton("Add");
        JButton editButton = new JButton("Edit");
        JButton deleteButton = new JButton("Delete");

        JPanel top = new JPanel(new FlowLayout(FlowLayout.LEFT));
        top.add(new JLabel("Search:"));
        top.add(searchField);
        top.add(searchButton);
        top.add(showAllButton);
        top.add(viewButton);
        top.add(addButton);
        top.add(editButton);
        top.add(deleteButton);

        add(top, BorderLayout.NORTH);
        add(new JScrollPane(table), BorderLayout.CENTER);
        add(status, BorderLayout.SOUTH);

        searchButton.addActionListener(e -> loadHouseholds());
        searchField.addActionListener(e -> loadHouseholds()); // Enter key
        showAllButton.addActionListener(e -> {
            searchField.setText("");
            loadHouseholds();
        });

        viewButton.addActionListener(e -> viewSelected());
        addButton.addActionListener(e -> addHousehold());
        editButton.addActionListener(e -> editSelected());
        deleteButton.addActionListener(e -> deleteSelected());
        table.addMouseListener(new MouseAdapter() {
            @Override
            public void mouseClicked(MouseEvent e) {
                if (e.getClickCount() == 2) { // double-click a row
                    viewSelected();
                }
            }
        });

        loadHouseholds();
    }

    /** Reads the selected row again from the database. Null if there is none. */
    private Details loadSelected() throws SQLException {
        int row = table.getSelectedRow(); // -1 means nothing is selected
        if (row == -1) {
            JOptionPane.showMessageDialog(this, "Select a household first.");
            return null;
        }
        String hhNo = (String) table.getValueAt(row, 0); // Reference column
        Details details = service.findDetails(hhNo);
        if (details == null) {
            JOptionPane.showMessageDialog(this, "That household no longer exists.");
            loadHouseholds();
        }
        return details;
    }

    private void viewSelected() {
        try {
            Details details = loadSelected();
            if (details != null) {
                new HouseholdDetailsDialog(SwingUtilities.getWindowAncestor(this),
                        details.household(), details.applications()).setVisible(true);
            }
        } catch (SQLException ex) {
            UiHelper.error(this, ex);
        }
    }

    private void addHousehold() {
        try {
            openForm(null);
        } catch (SQLException ex) {
            UiHelper.error(this, ex);
        }
    }

    private void editSelected() {
        try {
            Details details = loadSelected(); // latest saved values
            if (details != null) {
                openForm(details.household());
            }
        } catch (SQLException ex) {
            UiHelper.error(this, ex);
        }
    }

    private void deleteSelected() {
        try {
            Details details = loadSelected();
            if (details == null) {
                return;
            }
            Household household = details.household();
            int count = details.applications().size();
            if (count > 0) {
                JOptionPane.showMessageDialog(this, household.hhNo()
                        + " cannot be deleted because it has " + count + " application(s).",
                        "Cannot delete", JOptionPane.WARNING_MESSAGE);
                return;
            }

            if (!UiHelper.confirm(this, "Delete " + household.hhNo() + " ("
                    + household.repLast() + ", " + household.repFirst() + ")?\n\n"
                    + "Choose Yes only if this registration was entered in error.\n"
                    + "This cannot be undone.")) {
                return;
            }

            service.delete(household.hhNo());
            UiHelper.info(this, "Household deleted.");
            loadHouseholds();
        } catch (SQLException ex) {
            UiHelper.error(this, ex);
            loadHouseholds();
        }
    }

    /** Pass null to add, or a household to edit it. */
    private void openForm(Household household) throws SQLException {
        List<String[]> barangays = service.findBarangays();
        if (barangays.isEmpty()) {
            JOptionPane.showMessageDialog(this, "There are no barangays in the database yet,\n"
                    + "so a household cannot be saved. Add the barangay data first.",
                    "No barangays", JOptionPane.WARNING_MESSAGE);
            return;
        }
        HouseholdFormDialog form = new HouseholdFormDialog(
                SwingUtilities.getWindowAncestor(this), service, household, barangays);
        form.setVisible(true); // waits until the form closes

        String saved = form.getSavedNumber();
        if (saved != null) {
            searchField.setText("");
        }
        loadHouseholds(); // refresh, even after cancelling
        if (saved != null) {
            selectHousehold(saved);
        }
    }

    private void selectHousehold(String hhNo) {
        for (int row = 0; row < table.getRowCount(); row++) {
            if (hhNo.equalsIgnoreCase((String) table.getValueAt(row, 0))) {
                table.setRowSelectionInterval(row, row);
                table.scrollRectToVisible(table.getCellRect(row, 0, true));
                return;
            }
        }
    }

    private void loadHouseholds() {
        model.setRowCount(0); // clear old results
        try {
            List<Household> households = service.search(searchField.getText());
            for (Household h : households) {
                model.addRow(new Object[] {
                        h.hhNo(), h.repLast(), h.repFirst(), h.address(),
                        h.brgyCode() + " - " + h.brgyName(), h.size(),
                        h.income() == null ? "Unknown" : h.income(),
                        h.incomeDate(), h.regDate()});
            }
            if (!households.isEmpty()) {
                status.setText(households.size() + " household(s) found.");
            } else if (searchField.getText().isBlank()) {
                status.setText("No households are registered yet. Click Add to register one.");
            } else {
                status.setText("No households match your search. Try another keyword.");
            }
        } catch (IllegalArgumentException ex) {
            status.setText(ex.getMessage());
        } catch (SQLException ex) {
            status.setText("Could not load households.");
            UiHelper.error(this, ex);
        }
    }

    /** Reloads the list (used when switching back to this tab). */
    public void refresh() {
        loadHouseholds();
    }
}
