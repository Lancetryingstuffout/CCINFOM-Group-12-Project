package Views;

import DataAccessObjects.HousingUnitDao;

import javax.swing.*;
import javax.swing.table.DefaultTableModel;
import java.awt.*;

public class HousingUnitPanel extends JPanel {

    private final HousingUnitDao dao;

    private final JTextField unitNo = new JTextField(10);
    private final JTextField project = new JTextField(12);
    private final JTextField barangay = new JTextField(12);
    private final JTextField minCapacity = new JTextField(4);
    private final JComboBox<UiHelper.Choice> type, state;

    // columns returned by sp_unit_search
    private final DefaultTableModel model = UiHelper.tableModel("Unit", "Project code", "Project",
            "Address", "Barangay", "Type", "Floor area", "Capacity", "State", "Record date");
    private final JTable table = UiHelper.table(model);
    private final JLabel status = new JLabel(" ");

    public HousingUnitPanel(HousingUnitDao dao) throws Exception {
        super(new BorderLayout(8, 8));
        this.dao = dao;
        setBorder(BorderFactory.createEmptyBorder(10, 10, 10, 10));

        type = UiHelper.combo(dao.unitTypes(), true);
        // every unit state can be searched, including Reserved and Occupied
        java.util.List<String[]> states = new java.util.ArrayList<>();
        states.add(new String[]{"AVL", "Available"});
        states.add(new String[]{"RSV", "Reserved"});
        states.add(new String[]{"OCC", "Occupied"});
        states.add(new String[]{"MNT", "Maintenance"});
        states.add(new String[]{"RET", "Retired"});
        state = UiHelper.combo(states, true);

        // ---- search bar ----
        JPanel search = new JPanel(new GridLayout(2, 1));
        search.setBorder(BorderFactory.createTitledBorder("Search units (leave blank for no filter)"));
        JPanel row1 = new JPanel(new FlowLayout(FlowLayout.LEFT));
        JPanel row2 = new JPanel(new FlowLayout(FlowLayout.LEFT));
        row1.add(new JLabel("Unit")); row1.add(unitNo);
        row1.add(new JLabel("Project code/name")); row1.add(project);
        row1.add(new JLabel("Barangay code/name")); row1.add(barangay);
        row2.add(new JLabel("Type")); row2.add(type);
        row2.add(new JLabel("Min capacity")); row2.add(minCapacity);
        row2.add(new JLabel("State")); row2.add(state);
        JButton find = new JButton("Search");
        JButton clear = new JButton("Clear");
        row2.add(find); row2.add(clear);
        search.add(row1); search.add(row2);
        find.addActionListener(e -> search());
        clear.addActionListener(e -> {
            unitNo.setText(""); project.setText(""); barangay.setText(""); minCapacity.setText("");
            type.setSelectedIndex(0); state.setSelectedIndex(0);
            search();
        });
        add(search, BorderLayout.NORTH);

        // ---- results ----
        add(new JScrollPane(table), BorderLayout.CENTER);

        // ---- actions ----
        JButton addBtn = new JButton("Add unit");
        JButton editBtn = new JButton("Open / edit");
        JButton deleteBtn = new JButton("Delete");
        addBtn.addActionListener(e -> openDialog(null));
        editBtn.addActionListener(e -> {
            String unit = selectedUnit();
            if (unit != null) openDialog(unit);
        });
        deleteBtn.addActionListener(e -> delete());
        table.addMouseListener(new java.awt.event.MouseAdapter() {     // double-click opens the unit
            @Override public void mouseClicked(java.awt.event.MouseEvent e) {
                if (e.getClickCount() == 2 && selectedUnit() != null) openDialog(selectedUnit());
            }
        });

        JPanel bottom = new JPanel(new BorderLayout());
        JPanel buttons = new JPanel(new FlowLayout(FlowLayout.RIGHT));
        buttons.add(addBtn); buttons.add(editBtn); buttons.add(deleteBtn);
        bottom.add(status, BorderLayout.WEST);
        bottom.add(buttons, BorderLayout.EAST);
        add(bottom, BorderLayout.SOUTH);

        search();
    }

    private void search() {
        try {
            Integer min = UiHelper.whole(minCapacity, "Min capacity", false);
            UiHelper.fill(model, dao.searchUnits(UiHelper.text(unitNo), UiHelper.text(project),
                    UiHelper.text(barangay), UiHelper.code(type), min, UiHelper.code(state)));
            status.setText(model.getRowCount() == 0 ? "No units match the search." : model.getRowCount() + " unit(s)");
        } catch (Exception ex) {
            UiHelper.error(this, ex);
        }
    }

    private String selectedUnit() {
        Object v = UiHelper.selected(table, 0);
        if (v == null) JOptionPane.showMessageDialog(this, "Select a unit in the list first.");
        return v == null ? null : v.toString();
    }

    private void openDialog(String unit) {
        try {
            UnitDialog d = new UnitDialog(SwingUtilities.getWindowAncestor(this), dao, unit);
            d.setVisible(true);
            if (d.wasSaved()) search();
        } catch (Exception ex) {
            UiHelper.error(this, ex);
        }
    }

    private void delete() {
        String unit = selectedUnit();
        if (unit == null) return;
        if (!UiHelper.confirm(this, "Delete unit " + unit + "?\n\n"
                + "Only a unit entered by mistake, with no allocations, can be deleted.\n"
                + "A unit that is no longer used should be set to Retired instead.")) return;
        try {
            dao.deleteUnit(unit);
            UiHelper.info(this, "Unit " + unit + " deleted.");
            search();
        } catch (Exception ex) {
            UiHelper.error(this, ex);
        }
    }

    /** Reloads the list (used when another tab changes a unit's state). */
    public void refresh() { search(); }
}
