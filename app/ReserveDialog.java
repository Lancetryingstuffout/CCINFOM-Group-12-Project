package Views;

import DataAccessObjects.HousingUnitDao;

import javax.swing.*;
import javax.swing.table.DefaultTableModel;
import java.awt.*;
import java.time.LocalDate;


public class ReserveDialog extends JDialog {

    private final HousingUnitDao dao;
    private boolean saved = false;

    // columns returned by sp_alloc_eligible_apps / sp_alloc_eligible_units
    private final DefaultTableModel apps = UiHelper.tableModel("Application", "Household",
            "Representative", "Size (on application)", "Approved on", "Needed by");
    private final DefaultTableModel units = UiHelper.tableModel("Unit", "Project", "Address",
            "Type", "Floor area", "Capacity");
    private final JTable appTable = UiHelper.table(apps);
    private final JTable unitTable = UiHelper.table(units);
    private final JLabel unitNote = new JLabel("Select an application to see units that fit it.");

    private final JTextField allocNo = new JTextField(14);
    private final JTextField allocDate = new JTextField(LocalDate.now().toString(), 10);
    private final JTextField remarks = new JTextField(30);

    /** Use open() instead: it stops early when nothing can be allocated. */
    private ReserveDialog(Window owner, HousingUnitDao dao) {
        super(owner, "Reserve a unit", ModalityType.APPLICATION_MODAL);
        this.dao = dao;

        JPanel content = new JPanel(new BorderLayout(8, 8));
        content.setBorder(BorderFactory.createEmptyBorder(10, 10, 10, 10));

        JScrollPane appScroll = new JScrollPane(appTable);
        appScroll.setBorder(BorderFactory.createTitledBorder("1. Approved placement applications without a unit"));
        appScroll.setPreferredSize(new Dimension(760, 170));

        JPanel unitBox = new JPanel(new BorderLayout());
        unitBox.setBorder(BorderFactory.createTitledBorder("2. Available units with enough capacity"));
        JScrollPane unitScroll = new JScrollPane(unitTable);
        unitScroll.setPreferredSize(new Dimension(760, 170));
        unitBox.add(unitNote, BorderLayout.NORTH);
        unitBox.add(unitScroll, BorderLayout.CENTER);

        JPanel lists = new JPanel(new GridLayout(2, 1, 0, 8));
        lists.add(appScroll);
        lists.add(unitBox);
        content.add(lists, BorderLayout.CENTER);

        JPanel bottom = new JPanel(new BorderLayout());
        bottom.add(UiHelper.form(
                "3. Allocation reference", allocNo,
                "Allocation date (yyyy-MM-dd)", allocDate,
                "Remarks (optional)", remarks), BorderLayout.CENTER);
        JButton reserve = new JButton("Reserve unit");
        JButton cancel = new JButton("Close");
        reserve.addActionListener(e -> reserve());
        cancel.addActionListener(e -> dispose());
        JPanel buttons = new JPanel(new FlowLayout(FlowLayout.RIGHT));
        buttons.add(cancel);
        buttons.add(reserve);
        bottom.add(buttons, BorderLayout.SOUTH);
        content.add(bottom, BorderLayout.SOUTH);

        appTable.getSelectionModel().addListSelectionListener(e -> {
            if (!e.getValueIsAdjusting()) loadUnits();
        });

        setContentPane(content);
        pack();
        setLocationRelativeTo(owner);
    }

    /** Opens the dialog; returns true if a reservation was saved. */
    public static boolean open(Window owner, HousingUnitDao dao) {
        try {
            ReserveDialog d = new ReserveDialog(owner, dao);
            UiHelper.fill(d.apps, dao.eligibleApplications());
            if (d.apps.getRowCount() == 0) {
                JOptionPane.showMessageDialog(owner,
                        "There are no approved placement applications waiting for a unit.\n"
                      + "Nothing can be reserved right now.", "Reserve a unit", JOptionPane.INFORMATION_MESSAGE);
                return false;
            }
            d.setVisible(true);
            return d.saved;
        } catch (Exception ex) {
            UiHelper.error(owner, ex);
            return false;
        }
    }

    private void loadUnits() {
        Object app = UiHelper.selected(appTable, 0);
        units.setRowCount(0);
        if (app == null) return;
        try {
            UiHelper.fill(units, dao.eligibleUnits(app.toString()));
            unitNote.setText(units.getRowCount() == 0
                    ? "No Available unit has enough capacity for this household. It cannot be reserved now."
                    : units.getRowCount() + " unit(s) fit this household.");
        } catch (Exception ex) {
            UiHelper.error(this, ex);
        }
    }

    private void reserve() {
        try {
            Object app = UiHelper.selected(appTable, 0);
            Object unit = UiHelper.selected(unitTable, 0);
            if (app == null) throw new UiHelper.InputException("Select an application (list 1).");
            if (unit == null) throw new UiHelper.InputException("Select a unit (list 2).");
            String ref = UiHelper.text(allocNo);
            if (ref == null) throw new UiHelper.InputException("Allocation reference is required.");
            LocalDate date = UiHelper.date(this, allocDate, "Allocation date", true);

            dao.reserve(ref, app.toString(), unit.toString(), date, UiHelper.text(remarks));
            UiHelper.info(this, "Unit " + unit + " reserved for application " + app + ".");
            saved = true;
            dispose();
        } catch (Exception ex) {
            UiHelper.error(this, ex);
            loadUnits();      // the unit may have just been taken by someone else
        }
    }
}
