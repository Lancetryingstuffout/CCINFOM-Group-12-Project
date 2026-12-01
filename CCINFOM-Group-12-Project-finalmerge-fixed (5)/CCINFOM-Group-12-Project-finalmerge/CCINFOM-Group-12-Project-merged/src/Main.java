import DataAccessObjects.DBConnection;
import GUI.LabelFrame;
import GUI.Member1Frame;
import GUI.Member2Frame;
import GUI.Member3Frame;
import GUI.Member4Frame;

import javax.swing.*;
import java.awt.*;

public class Main {
    public static void main(String[] args) {
        SwingUtilities.invokeLater(() -> {
            // log in first; what the account may do comes from its database role
            if (!DBConnection.login(null)) System.exit(0);

            JFrame menu = new JFrame("Housing and Amelioration Program Management");
            JPanel p = new JPanel(new GridLayout(7, 1, 10, 10));
            p.setBorder(BorderFactory.createEmptyBorder(20, 20, 20, 20));

            JLabel who = new JLabel("Logged in as " + DBConnection.currentUser()
                    + " (" + DBConnection.currentRole() + ")", SwingConstants.CENTER);
            JButton households   = new JButton("Households");
            JButton units        = new JButton("Housing Units and Allocations");
            JButton applications = new JButton("Applications");
            JButton releases     = new JButton("Assistance Releases");
            JButton labels       = new JButton("Shared Labels (barangays, projects, items)");
            JButton exit         = new JButton("Exit");

            households.addActionListener(e -> Member1Frame.open());
            units.addActionListener(e -> Member2Frame.open());
            applications.addActionListener(e -> Member3Frame.open());
            releases.addActionListener(e -> Member4Frame.open());
            labels.addActionListener(e -> LabelFrame.open());
            exit.addActionListener(e -> System.exit(0));

            p.add(who);
            for (JButton b : new JButton[]{households, units, applications, releases, labels, exit}) p.add(b);
            menu.setContentPane(p);
            menu.setDefaultCloseOperation(JFrame.EXIT_ON_CLOSE);   // only the menu exits the app
            menu.setSize(420, 410);
            menu.setLocationRelativeTo(null);
            menu.setVisible(true);
        });
    }
}
