package GUI;

import DataAccessObjects.HousingUnitDao;
import DataAccessObjects.HousingUnitDao.Unit;

import javax.swing.*;
import javax.swing.table.DefaultTableModel;
import java.awt.*;
import java.math.BigDecimal;
import java.time.LocalDate;


public class UnitDialog extends JDialog {

    private final HousingUnitDao dao;
    private final Unit loaded;          // the unit as it was opened (null when adding)
    private boolean saved = false;

    private final JTextField unitNo = new JTextField(14);
    private final JTextField address = new JTextField(28);
    private final JTextField floorArea = new JTextField(8);
    private final JTextField capacity = new JTextField(5);
    private final JTextField recDate = new JTextField(10);
    private final JComboBox<UiHelper.Choice> project, barangay, type, state;

    public UnitDialog(Window owner, HousingUnitDao dao, String unitNoToEdit) throws Exception {
        super(owner, unitNoToEdit == null ? "Add housing unit" : "Edit housing unit " + unitNoToEdit,
              ModalityType.APPLICATION_MODAL);
        this.dao = dao;

        project  = UiHelper.combo(dao.projects(), false);
        barangay = UiHelper.combo(dao.barangays(), false);
        // the barangay is the project's, so it follows the project and can't be picked separately
        barangay.setEnabled(false);
        java.util.Map<String, String> projectBrgy = new java.util.HashMap<>();
        for (String[] r : dao.projectBarangays()) projectBrgy.put(r[0], r[1]);
        project.addActionListener(e -> UiHelper.select(barangay, projectBrgy.get(UiHelper.code(project))));
        UiHelper.select(barangay, projectBrgy.get(UiHelper.code(project)));
        type     = UiHelper.combo(dao.unitTypes(), false);
        state    = UiHelper.combo(dao.unitStates(), false);   // Available, Maintenance, Retired

        JPanel content = new JPanel(new BorderLayout(8, 8));
        content.setBorder(BorderFactory.createEmptyBorder(10, 10, 10, 10));

        if (unitNoToEdit == null) {
            loaded = null;
            recDate.setText(LocalDate.now().toString());
            UiHelper.select(state, "AVL");
        } else {
            loaded = dao.readUnit(unitNoToEdit);
            if (loaded == null) throw new Exception("That unit no longer exists.");
            unitNo.setText(loaded.unitNo);
            unitNo.setEditable(false);                         // the reference never changes
            address.setText(loaded.address);
            floorArea.setText(loaded.floorArea.toPlainString());
            capacity.setText(String.valueOf(loaded.capacity));
            recDate.setText(loaded.recDate.toString());
            UiHelper.select(project, loaded.projCode);
            UiHelper.select(barangay, loaded.brgyCode);
            UiHelper.select(type, loaded.typeCode);
            if (loaded.statCode.equals("RSV") || loaded.statCode.equals("OCC")) {
                // Reserved/Occupied come from the allocation workflow: show it, but don't allow changing it here
                state.removeAllItems();
                state.addItem(new UiHelper.Choice(loaded.statCode,
                        loaded.statCode.equals("RSV") ? "Reserved" : "Occupied"));
                state.setEnabled(false);
            } else {
                UiHelper.select(state, loaded.statCode);
            }
        }

        content.add(UiHelper.form(
                "Unit reference", unitNo,
                "Project", project,
                "Address", address,
                "Barangay (from project)", barangay,
                "Unit type", type,
                "Floor area (sq m)", floorArea,
                "Capacity (persons)", capacity,
                "Record date (yyyy-MM-dd)", recDate,
                "Current state", state), BorderLayout.NORTH);

        if (loaded != null) {
            DefaultTableModel history = UiHelper.tableModel("Allocation", "Application", "Household",
                    "Last name", "First name", "Allocated", "Moved in", "Ended", "State", "Remarks");
            UiHelper.fill(history, dao.readUnitHistory(loaded.unitNo));
            JScrollPane scroll = new JScrollPane(UiHelper.table(history));
            scroll.setPreferredSize(new Dimension(950, 160));
            scroll.setBorder(BorderFactory.createTitledBorder("Allocation history (read only)"));
            content.add(scroll, BorderLayout.CENTER);
        }

        JButton save = new JButton(loaded == null ? "Add unit" : "Save changes");
        JButton cancel = new JButton("Cancel");
        save.addActionListener(e -> save());
        cancel.addActionListener(e -> dispose());
        JPanel buttons = new JPanel(new FlowLayout(FlowLayout.RIGHT));
        buttons.add(cancel);
        buttons.add(save);
        content.add(buttons, BorderLayout.SOUTH);

        setContentPane(content);
        getRootPane().setDefaultButton(save);
        pack();
        setLocationRelativeTo(owner);
    }

    private void save() {
        try {
            Unit u = new Unit();
            u.unitNo = UiHelper.text(unitNo);
            u.address = UiHelper.text(address);
            if (u.unitNo == null) throw new UiHelper.InputException("Unit reference is required.");
            if (u.address == null) throw new UiHelper.InputException("Address is required.");
            u.projCode = UiHelper.code(project);
            u.brgyCode = UiHelper.code(barangay);
            u.typeCode = UiHelper.code(type);
            u.statCode = UiHelper.code(state);
            try {
                u.floorArea = new BigDecimal(floorArea.getText().trim());
            } catch (NumberFormatException ex) {
                throw new UiHelper.InputException("Floor area must be a number, e.g. 32.5.");
            }
            u.capacity = UiHelper.whole(capacity, "Capacity", true);
            u.recDate = UiHelper.date(this, recDate, "Record date", true);

            if (loaded == null) {
                dao.createUnit(u);
                UiHelper.info(this, "Unit " + u.unitNo + " added.");
            } else {
                dao.updateUnit(loaded, u);      // refused if someone else saved since it was opened
                UiHelper.info(this, "Unit " + u.unitNo + " saved.");
            }
            saved = true;
            dispose();
        } catch (Exception ex) {
            UiHelper.error(this, ex);
        }
    }

    /** True if the unit was added or saved. */
    public boolean wasSaved() { return saved; }
}
