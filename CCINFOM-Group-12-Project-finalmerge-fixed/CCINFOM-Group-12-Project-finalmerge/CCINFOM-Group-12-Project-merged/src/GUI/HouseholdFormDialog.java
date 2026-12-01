package GUI;

import DataAccessObjects.HouseholdDao.Household;
import java.awt.BorderLayout;
import java.awt.FlowLayout;
import java.awt.GridLayout;
import java.awt.Window;
import java.sql.SQLException;
import java.time.LocalDate;
import java.util.List;
import javax.swing.*;

/** One form for both Add and Edit. */
public class HouseholdFormDialog extends JDialog {
    private final HouseholdService service;
    private final Household original; // null means we are adding
    private String savedNumber;       // stays null if nothing was saved

    private final JTextField hhNoField = new JTextField();
    private final JTextField lastField = new JTextField();
    private final JTextField firstField = new JTextField();
    private final JTextField addressField = new JTextField();
    private final JComboBox<UiHelper.Choice> barangayBox;
    private final JTextField sizeField = new JTextField();
    private final JTextField incomeField = new JTextField();
    private final JTextField incomeDateField = new JTextField();
    private final JTextField phoneField = new JTextField();
    private final JTextField regDateField = new JTextField();

    public HouseholdFormDialog(Window owner, HouseholdService service, Household original,
            List<String[]> barangays) {
        super(owner, original == null ? "Add household" : "Edit household",
                ModalityType.APPLICATION_MODAL);
        this.service = service;
        this.original = original;

        barangayBox = UiHelper.combo(barangays, false);
        barangayBox.setSelectedIndex(-1); // force the user to choose

        JPanel form = new JPanel(new GridLayout(0, 2, 8, 6));
        addRow(form, "Reference *", hhNoField);
        addRow(form, "Family name *", lastField);
        addRow(form, "Given name *", firstField);
        addRow(form, "Address *", addressField);
        addRow(form, "Barangay *", barangayBox);
        addRow(form, "Household size *", sizeField);
        addRow(form, "Income (blank = unknown)", incomeField);
        addRow(form, "Income date (YYYY-MM-DD)", incomeDateField);
        addRow(form, "Phone (optional)", phoneField);
        addRow(form, "Registered (YYYY-MM-DD) *", regDateField);

        if (original == null) {
            regDateField.setText(LocalDate.now().toString());
        } else {
            fillFields(original);
            hhNoField.setEditable(false);    // the reference never changes
            regDateField.setEditable(false); // kept so it stays before applications
        }

        JButton saveButton = new JButton("Save");
        JButton cancelButton = new JButton("Cancel");
        saveButton.addActionListener(e -> save());
        cancelButton.addActionListener(e -> dispose());

        JPanel buttons = new JPanel(new FlowLayout(FlowLayout.RIGHT));
        buttons.add(saveButton);
        buttons.add(cancelButton);

        JPanel content = new JPanel(new BorderLayout(8, 8));
        content.setBorder(BorderFactory.createEmptyBorder(12, 12, 12, 12));
        content.add(form, BorderLayout.CENTER);
        content.add(buttons, BorderLayout.SOUTH);

        setContentPane(content);
        getRootPane().setDefaultButton(saveButton); // Enter = Save
        pack();
        setSize(Math.max(getWidth(), 560), getHeight());
        setLocationRelativeTo(owner);
    }

    /** The saved reference, or null if the user cancelled. */
    public String getSavedNumber() {
        return savedNumber;
    }

    private void addRow(JPanel panel, String label, JComponent input) {
        panel.add(new JLabel(label));
        panel.add(input);
    }

    private void fillFields(Household h) {
        hhNoField.setText(h.hhNo());
        lastField.setText(h.repLast());
        firstField.setText(h.repFirst());
        addressField.setText(h.address());
        UiHelper.select(barangayBox, h.brgyCode());
        sizeField.setText(String.valueOf(h.size()));
        incomeField.setText(h.income() == null ? "" : h.income().toPlainString());
        incomeDateField.setText(h.incomeDate() == null ? "" : h.incomeDate().toString());
        phoneField.setText(h.phone() == null ? "" : h.phone());
        regDateField.setText(h.regDate().toString());
    }

    private void save() {
        try {
            // throws IllegalArgumentException if something is invalid
            Household input = service.validate(readForm(), original);

            if (original == null) {
                List<String> matches = service.findPossibleMatches(input);
                if (!matches.isEmpty() && !confirmNewHousehold(matches)) {
                    return;
                }
                service.add(input, !matches.isEmpty());
            } else {
                service.update(original, input);
            }

            savedNumber = input.hhNo();
            UiHelper.info(this, "Household saved.");
            dispose();
        } catch (IllegalArgumentException ex) {
            UiHelper.error(this, ex);
        } catch (SQLException ex) {
            UiHelper.error(this, ex);
            // loaded values are outdated: close so the form is opened again
            if (String.valueOf(ex.getMessage()).contains("Another user changed")) {
                dispose();
            }
        }
    }

    /** Collects the text typed in the form. */
    private HouseholdService.Input readForm() {
        return new HouseholdService.Input(
                hhNoField.getText(), lastField.getText(), firstField.getText(),
                addressField.getText(), UiHelper.code(barangayBox),
                sizeField.getText(), incomeField.getText(), incomeDateField.getText(),
                phoneField.getText(), regDateField.getText());
    }

    /** Shows similar households. Returns true if this is a different one. */
    private boolean confirmNewHousehold(List<String> matches) {
        String list = String.join("\n", matches.subList(0, Math.min(5, matches.size())));
        if (matches.size() > 5) {
            list += "\n...and " + (matches.size() - 5) + " more";
        }
        Object[] options = {"Save anyway", "Go back"};
        int choice = JOptionPane.showOptionDialog(this,
                "Possible matches found:\n\n" + list + "\n\nIs this a different household?",
                "Check for duplicates", JOptionPane.DEFAULT_OPTION,
                JOptionPane.WARNING_MESSAGE, null, options, options[1]);
        return choice == 0;
    }
}
