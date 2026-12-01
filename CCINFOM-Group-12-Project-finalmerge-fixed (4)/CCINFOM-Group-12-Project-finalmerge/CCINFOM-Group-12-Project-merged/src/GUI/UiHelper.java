package GUI;

import DataAccessObjects.HousingUnitDao;

import javax.swing.*;
import javax.swing.table.DefaultTableModel;
import java.awt.*;
import java.sql.SQLException;
import java.time.LocalDate;
import java.time.format.DateTimeParseException;
import java.util.List;

/** Small helpers shared by Member 2's screens. */
public class UiHelper {

    /** A dropdown entry: shows the name, keeps the code. */
    public static class Choice {
        public final String code, name;
        public Choice(String code, String name) { this.code = code; this.name = name; }
        @Override public String toString() { return name; }
    }

    /** Fills a combo box from {code, name} rows. If withAny, the first entry means "no filter". */
    public static JComboBox<Choice> combo(List<String[]> rows, boolean withAny) {
        JComboBox<Choice> box = new JComboBox<>();
        if (withAny) box.addItem(new Choice(null, "(any)"));
        for (String[] r : rows) box.addItem(new Choice(r[0], r[1]));
        return box;
    }

    /** The selected code, or null for "(any)". */
    public static String code(JComboBox<Choice> box) {
        Choice c = (Choice) box.getSelectedItem();
        return c == null ? null : c.code;
    }

    /** Selects the entry with this code. */
    public static void select(JComboBox<Choice> box, String code) {
        for (int i = 0; i < box.getItemCount(); i++) {
            if (code != null && code.equals(box.getItemAt(i).code)) { box.setSelectedIndex(i); return; }
        }
    }

    /** Selects the entry with this code, or leaves the "(choose ...)" prompt when not found. */
    public static void selectItem(JComboBox<Choice> box, String code) {
        select(box, code);
    }

    /** A read-only table model with these column titles. */
    public static DefaultTableModel tableModel(String... columns) {
        return new DefaultTableModel(columns, 0) {
            @Override public boolean isCellEditable(int row, int col) { return false; }
        };
    }

    /** Replaces the rows of a table model. */
    public static void fill(DefaultTableModel model, List<Object[]> rows) {
        model.setRowCount(0);
        for (Object[] r : rows) model.addRow(r);
    }

    /** A JTable with one-row selection. */
    public static JTable table(DefaultTableModel model) {
        JTable t = new JTable(model);
        t.setSelectionMode(ListSelectionModel.SINGLE_SELECTION);
        t.setAutoCreateRowSorter(true);
        t.setFillsViewportHeight(true);
        return t;
    }

    /** Value of a column in the selected row (using the model's row number), or null. */
    public static Object selected(JTable table, int column) {
        int view = table.getSelectedRow();
        if (view < 0) return null;
        return table.getModel().getValueAt(table.convertRowIndexToModel(view), column);
    }

    // ---- input parsing: each shows a message and returns null if the input is bad ----

    /** Blank -> null. Otherwise must be yyyy-MM-dd. */
    public static LocalDate date(Component parent, JTextField field, String label, boolean required)
            throws InputException {
        String s = field.getText().trim();
        if (s.isEmpty()) {
            if (required) throw new InputException(label + " is required (yyyy-MM-dd).");
            return null;
        }
        try {
            return LocalDate.parse(s);
        } catch (DateTimeParseException e) {
            throw new InputException(label + " must be a date in the form yyyy-MM-dd, e.g. 2026-11-30.");
        }
    }

    /** Blank -> null. Otherwise must be a whole number. */
    public static Integer whole(JTextField field, String label, boolean required) throws InputException {
        String s = field.getText().trim();
        if (s.isEmpty()) {
            if (required) throw new InputException(label + " is required.");
            return null;
        }
        try {
            return Integer.parseInt(s);
        } catch (NumberFormatException e) {
            throw new InputException(label + " must be a whole number.");
        }
    }

    public static String text(JTextField field) {
        String s = field.getText().trim();
        return s.isEmpty() ? null : s;
    }

    /** Thrown when a form field is invalid; the message is shown to the user. */
    public static class InputException extends Exception {
        public InputException(String message) { super(message); }
    }

    // ---- messages -----------------------------------------------------------------

    public static void error(Component parent, Exception e) {
        String msg = (e instanceof SQLException) ? HousingUnitDao.userMessage((SQLException) e) : e.getMessage();
        JOptionPane.showMessageDialog(parent, msg, "Cannot save", JOptionPane.ERROR_MESSAGE);
    }

    public static void info(Component parent, String msg) {
        JOptionPane.showMessageDialog(parent, msg, "Done", JOptionPane.INFORMATION_MESSAGE);
    }

    public static boolean confirm(Component parent, String msg) {
        return JOptionPane.showConfirmDialog(parent, msg, "Please confirm",
                JOptionPane.YES_NO_OPTION, JOptionPane.WARNING_MESSAGE) == JOptionPane.YES_OPTION;
    }

    /** A two-column form: label on the left, field on the right. */
    public static JPanel form(Object... labelsAndFields) {
        JPanel p = new JPanel(new GridBagLayout());
        GridBagConstraints c = new GridBagConstraints();
        c.insets = new Insets(4, 6, 4, 6);
        c.anchor = GridBagConstraints.WEST;
        for (int i = 0; i < labelsAndFields.length; i += 2) {
            c.gridx = 0; c.gridy = i / 2; c.fill = GridBagConstraints.NONE; c.weightx = 0;
            p.add(new JLabel(labelsAndFields[i].toString()), c);
            c.gridx = 1; c.fill = GridBagConstraints.HORIZONTAL; c.weightx = 1;
            p.add((Component) labelsAndFields[i + 1], c);
        }
        return p;
    }
}
