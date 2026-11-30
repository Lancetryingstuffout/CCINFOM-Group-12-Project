package Views;

import DataAccessObjects.HousingUnitDao;

import javax.swing.*;
import javax.swing.table.DefaultTableModel;
import java.awt.*;
import java.time.LocalDate;


public class AllocationPanel extends JPanel {

    private final HousingUnitDao dao;
    private final Runnable unitsChanged;      // tells the Housing Units tab to reload

    private final JTextField allocNo = new JTextField(10);
    private final JTextField appNo = new JTextField(10);
    private final JTextField hhNo = new JTextField(8);
    private final JTextField unitNo = new JTextField(8);
    private final JTextField from = new JTextField(9);
    private final JTextField to = new JTextField(9);
    private final JComboBox<UiHelper.Choice> state;

    // columns returned by sp_alloc_search
    private static final int COL_ALLOC = 0, COL_UNIT = 4, COL_ALLOCDT = 5, COL_MOVEIN = 6, COL_STATE = 8;
    private final DefaultTableModel model = UiHelper.tableModel("Allocation", "Application", "Household",
            "Representative", "Unit", "Allocated", "Moved in", "Ended", "State");
    private final JTable table = UiHelper.table(model);
    private final JLabel status = new JLabel(" ");

    public AllocationPanel(HousingUnitDao dao, Runnable unitsChanged) throws Exception {
        super(new BorderLayout(8, 8));
        this.dao = dao;
        this.unitsChanged = unitsChanged;
        setBorder(BorderFactory.createEmptyBorder(10, 10, 10, 10));
        state = UiHelper.combo(dao.allocationStates(), true);

        // ---- search bar ----
        JPanel search = new JPanel(new GridLayout(2, 1));
        search.setBorder(BorderFactory.createTitledBorder("Search allocations (leave blank for no filter; dates yyyy-MM-dd)"));
        JPanel row1 = new JPanel(new FlowLayout(FlowLayout.LEFT));
        JPanel row2 = new JPanel(new FlowLayout(FlowLayout.LEFT));
        row1.add(new JLabel("Allocation")); row1.add(allocNo);
        row1.add(new JLabel("Application")); row1.add(appNo);
        row1.add(new JLabel("Household")); row1.add(hhNo);
        row1.add(new JLabel("Unit")); row1.add(unitNo);
        row2.add(new JLabel("Allocated from")); row2.add(from);
        row2.add(new JLabel("to")); row2.add(to);
        row2.add(new JLabel("State")); row2.add(state);
        JButton find = new JButton("Search");
        JButton clear = new JButton("Clear");
        row2.add(find); row2.add(clear);
        search.add(row1); search.add(row2);
        find.addActionListener(e -> search());
        clear.addActionListener(e -> {
            for (JTextField f : new JTextField[]{allocNo, appNo, hhNo, unitNo, from, to}) f.setText("");
            state.setSelectedIndex(0);
            search();
        });
        add(search, BorderLayout.NORTH);

        add(new JScrollPane(table), BorderLayout.CENTER);

        // ---- actions ----
        JButton reserve = new JButton("Reserve unit...");
        JButton moveIn = new JButton("Record move-in");
        JButton end = new JButton("End occupancy");
        JButton cancel = new JButton("Cancel reservation");
        JButton correct = new JButton("Correct dates");
        JButton delete = new JButton("Delete (entered by mistake)");

        reserve.addActionListener(e -> {
            if (ReserveDialog.open(SwingUtilities.getWindowAncestor(this), dao)) changed();
        });
        moveIn.addActionListener(e -> dateAction("Record move-in", "Move-in date", "Reserved", "moveIn"));
        end.addActionListener(e -> dateAction("End occupancy", "End date", "Occupied", "end"));
        cancel.addActionListener(e -> dateAction("Cancel reservation", "Cancellation date", "Reserved", "cancel"));
        correct.addActionListener(e -> correct());
        delete.addActionListener(e -> delete());

        JPanel bottom = new JPanel(new BorderLayout());
        JPanel buttons = new JPanel(new FlowLayout(FlowLayout.RIGHT));
        for (JButton b : new JButton[]{reserve, moveIn, end, cancel, correct, delete}) buttons.add(b);
        bottom.add(status, BorderLayout.WEST);
        bottom.add(buttons, BorderLayout.EAST);
        add(bottom, BorderLayout.SOUTH);

        search();
    }

    private void search() {
        try {
            UiHelper.fill(model, dao.searchAllocations(UiHelper.text(allocNo), UiHelper.text(appNo),
                    UiHelper.text(hhNo), UiHelper.text(unitNo),
                    UiHelper.date(this, from, "From date", false), UiHelper.date(this, to, "To date", false),
                    UiHelper.code(state)));
            status.setText(model.getRowCount() == 0 ? "No allocations match the search." : model.getRowCount() + " allocation(s)");
        } catch (Exception ex) {
            UiHelper.error(this, ex);
        }
    }

    private void changed() {
        search();
        unitsChanged.run();
    }

    private String selectedAlloc() {
        Object v = UiHelper.selected(table, COL_ALLOC);
        if (v == null) JOptionPane.showMessageDialog(this, "Select an allocation in the list first.");
        return v == null ? null : v.toString();
    }

    /** Move-in, end and cancel all ask for one date and optional remarks. */
    private void dateAction(String title, String dateLabel, String requiredState, String action) {
        String alloc = selectedAlloc();
        if (alloc == null) return;
        Object current = UiHelper.selected(table, COL_STATE);
        if (!requiredState.equals(current)) {
            JOptionPane.showMessageDialog(this, title + " only works on a " + requiredState
                    + " allocation. " + alloc + " is " + current + ".");
            return;
        }
        JTextField date = new JTextField(LocalDate.now().toString(), 10);
        JTextField remarks = new JTextField(30);
        int ok = JOptionPane.showConfirmDialog(this,
                UiHelper.form("Allocation", new JLabel(alloc + "  (unit " + UiHelper.selected(table, COL_UNIT) + ")"),
                        dateLabel + " (yyyy-MM-dd)", date,
                        "Remarks (optional)", remarks),
                title, JOptionPane.OK_CANCEL_OPTION, JOptionPane.PLAIN_MESSAGE);
        if (ok != JOptionPane.OK_OPTION) return;
        try {
            LocalDate d = UiHelper.date(this, date, dateLabel, true);
            String r = UiHelper.text(remarks);
            switch (action) {
                case "moveIn" -> dao.moveIn(alloc, d, r);
                case "end"    -> dao.endOccupancy(alloc, d, r);
                default       -> dao.cancelReservation(alloc, d, r);
            }
            UiHelper.info(this, title + " saved for " + alloc + ".");
            changed();
        } catch (Exception ex) {
            UiHelper.error(this, ex);
            search();     // the allocation may have been changed by someone else
        }
    }

    /** Fix a wrongly typed allocation or move-in date on an active allocation. */
    private void correct() {
        String alloc = selectedAlloc();
        if (alloc == null) return;
        LocalDate oldAlloc = toDate(UiHelper.selected(table, COL_ALLOCDT));
        LocalDate oldMoveIn = toDate(UiHelper.selected(table, COL_MOVEIN));

        JTextField allocDate = new JTextField(oldAlloc.toString(), 10);
        JTextField moveInDate = new JTextField(oldMoveIn == null ? "" : oldMoveIn.toString(), 10);
        moveInDate.setEnabled(oldMoveIn != null);       // only an Occupied allocation has a move-in date
        JTextField remarks = new JTextField(30);
        int ok = JOptionPane.showConfirmDialog(this,
                UiHelper.form("Allocation", new JLabel(alloc),
                        "Allocation date (yyyy-MM-dd)", allocDate,
                        "Move-in date (yyyy-MM-dd)", moveInDate,
                        "Reason / remarks", remarks),
                "Correct dates (Reserved or Occupied only)", JOptionPane.OK_CANCEL_OPTION, JOptionPane.PLAIN_MESSAGE);
        if (ok != JOptionPane.OK_OPTION) return;
        try {
            LocalDate newAlloc = UiHelper.date(this, allocDate, "Allocation date", true);
            LocalDate newMoveIn = oldMoveIn == null ? null : UiHelper.date(this, moveInDate, "Move-in date", true);
            dao.correctAllocation(alloc, oldAlloc, oldMoveIn, newAlloc, newMoveIn, UiHelper.text(remarks));
            UiHelper.info(this, "Dates corrected for " + alloc + ".");
            changed();
        } catch (Exception ex) {
            UiHelper.error(this, ex);
            search();
        }
    }

    /** Remove an allocation that was entered by mistake (not a real move-out or cancellation). */
    private void delete() {
        String alloc = selectedAlloc();
        if (alloc == null) return;
        JCheckBox mistake = new JCheckBox("I confirm " + alloc + " was entered by mistake.");
        int ok = JOptionPane.showConfirmDialog(this, new Object[]{
                        "Delete allocation " + alloc + "?",
                        "Use this only for an allocation that should never have been saved.",
                        "For a real move-out use \"End occupancy\"; for a withdrawn reservation use \"Cancel reservation\".",
                        mistake},
                "Delete allocation", JOptionPane.OK_CANCEL_OPTION, JOptionPane.WARNING_MESSAGE);
        if (ok != JOptionPane.OK_OPTION) return;
        try {
            dao.deleteErroneousAllocation(alloc, mistake.isSelected());
            UiHelper.info(this, "Allocation " + alloc + " deleted.");
            changed();
        } catch (Exception ex) {
            UiHelper.error(this, ex);
        }
    }

    /** JDBC drivers return DATE columns as java.sql.Date or LocalDate. */
    private static LocalDate toDate(Object o) {
        if (o == null) return null;
        if (o instanceof LocalDate) return (LocalDate) o;
        return ((java.sql.Date) o).toLocalDate();
    }

    public void refresh() { search(); }
}
