-- GROUP 12: Housing and Amelioration Program Management
-- Database: G12_houseaid  
-- Using: MySQL 8.0 / InnoDB
-- Run when database is empty pls so it worky
-- Merged the initial dbscript with the new one

CREATE DATABASE IF NOT EXISTS G12_houseaid;
USE G12_houseaid;

-- Reference tables
CREATE TABLE appstats (
  statcode VARCHAR(3)   PRIMARY KEY,
  statname VARCHAR(20)  NOT NULL UNIQUE,
  statdesc VARCHAR(180) NOT NULL,
  active   TINYINT      NOT NULL DEFAULT 1,
  CONSTRAINT ck_appstats_active CHECK (active IN (0,1))
) ENGINE=InnoDB;

CREATE TABLE unittypes (
  typecode VARCHAR(3)   PRIMARY KEY,
  typename VARCHAR(20)  NOT NULL UNIQUE,
  typedesc VARCHAR(180) NOT NULL,
  active   TINYINT      NOT NULL DEFAULT 1,
  CONSTRAINT ck_unittypes_active CHECK (active IN (0,1))
) ENGINE=InnoDB;

CREATE TABLE unitstats (
  statcode VARCHAR(3)   PRIMARY KEY,
  statname VARCHAR(20)  NOT NULL UNIQUE,
  statdesc VARCHAR(180) NOT NULL,
  active   TINYINT      NOT NULL DEFAULT 1,
  CONSTRAINT ck_unitstats_active CHECK (active IN (0,1))
) ENGINE=InnoDB;

CREATE TABLE allocstats (
  statcode VARCHAR(3)   PRIMARY KEY,
  statname VARCHAR(20)  NOT NULL UNIQUE,
  statdesc VARCHAR(180) NOT NULL,
  active   TINYINT      NOT NULL DEFAULT 1,
  CONSTRAINT ck_allocstats_active CHECK (active IN (0,1))
) ENGINE=InnoDB;

CREATE TABLE purposes (
  purpcode VARCHAR(3)   PRIMARY KEY,
  purpname VARCHAR(20)  NOT NULL UNIQUE,
  purpdesc VARCHAR(180) NOT NULL,
  active   TINYINT      NOT NULL DEFAULT 1,
  CONSTRAINT ck_purposes_active CHECK (active IN (0,1))
) ENGINE=InnoDB;

CREATE TABLE paymodes (
  modecode VARCHAR(3)   PRIMARY KEY,
  modename VARCHAR(20)  NOT NULL UNIQUE,
  modedesc VARCHAR(180) NOT NULL,
  active   TINYINT      NOT NULL DEFAULT 1,
  CONSTRAINT ck_paymodes_active CHECK (active IN (0,1))
) ENGINE=InnoDB;

CREATE TABLE barangays (
  brgycode VARCHAR(12)  PRIMARY KEY,
  brgyname VARCHAR(100) NOT NULL,
  CONSTRAINT ck_barangays_text CHECK (TRIM(brgycode) <> '' AND TRIM(brgyname) <> '')
) ENGINE=InnoDB;

CREATE TABLE projects (
  projcode VARCHAR(12)  PRIMARY KEY,
  projname VARCHAR(100) NOT NULL,
  brgycode VARCHAR(12)  NOT NULL,
  CONSTRAINT fk_barangay_project FOREIGN KEY (brgycode) REFERENCES barangays(brgycode),
  CONSTRAINT ck_projects_text CHECK (TRIM(projcode) <> '' AND TRIM(projname) <> '')
) ENGINE=InnoDB;

CREATE TABLE items (
  itemcode VARCHAR(16)  PRIMARY KEY,
  itemname VARCHAR(120) NOT NULL,
  measure  VARCHAR(24)  NOT NULL,
  CONSTRAINT ck_items_text CHECK (TRIM(itemcode) <> '' AND TRIM(itemname) <> '' AND TRIM(measure) <> '')
) ENGINE=InnoDB;

-- Core tables
CREATE TABLE households (
  hh_no    VARCHAR(16)   PRIMARY KEY,
  rep_last VARCHAR(80)   NOT NULL,
  rep_frst VARCHAR(100)  NOT NULL,
  address  VARCHAR(200)  NOT NULL,
  brgycode VARCHAR(12)   NOT NULL,
  hhsize   SMALLINT      NOT NULL,
  income   DECIMAL(12,2),
  incdate  DATE,
  phone    VARCHAR(30),
  regdate  DATE          NOT NULL,
  CONSTRAINT fk_barangay_household FOREIGN KEY (brgycode) REFERENCES barangays(brgycode),
  CONSTRAINT ck_households_text   CHECK (TRIM(hh_no) <> '' AND TRIM(rep_last) <> '' AND TRIM(rep_frst) <> '' AND TRIM(address) <> ''),
  CONSTRAINT ck_households_ref_format CHECK (REGEXP_LIKE(hh_no, '^HH-[0-9]{5}$', 'c')),            -- e.g. HH-00001
  CONSTRAINT ck_households_size   CHECK (hhsize > 0),
  CONSTRAINT ck_households_income CHECK ((income IS NULL AND incdate IS NULL) OR (income >= 0 AND incdate IS NOT NULL))
) ENGINE=InnoDB;

CREATE TABLE applications (
  app_no   VARCHAR(20)   PRIMARY KEY,
  hh_no    VARCHAR(16)   NOT NULL,
  appdate  DATE          NOT NULL,
  aidtype  ENUM('HousingPlacement','HomeRepair') NOT NULL,
  statcode VARCHAR(3)    NOT NULL DEFAULT 'SUB',
  decdate  DATE,
  hhsize   SMALLINT      NOT NULL,
  income   DECIMAL(12,2),
  incdate  DATE,
  brgycode VARCHAR(12)   NOT NULL,
  CONSTRAINT fk_household_application FOREIGN KEY (hh_no)    REFERENCES households(hh_no),
  CONSTRAINT fk_appstat_application   FOREIGN KEY (statcode) REFERENCES appstats(statcode),
  CONSTRAINT fk_barangay_application  FOREIGN KEY (brgycode) REFERENCES barangays(brgycode),
  CONSTRAINT ck_applications_text     CHECK (TRIM(app_no) <> ''),
  CONSTRAINT ck_applications_ref_format CHECK (REGEXP_LIKE(app_no, '^HA-[0-9]{4}-[0-9]{5}$', 'c')), -- e.g. HA-2026-00001
  CONSTRAINT ck_applications_size     CHECK (hhsize > 0),
  CONSTRAINT ck_applications_income   CHECK ((income IS NULL AND incdate IS NULL) OR (income >= 0 AND incdate IS NOT NULL)),
  CONSTRAINT ck_applications_decision CHECK (
       (statcode IN ('APR','REJ') AND decdate IS NOT NULL AND decdate >= appdate)
    OR (statcode NOT IN ('APR','REJ') AND decdate IS NULL))
) ENGINE=InnoDB;

CREATE TABLE placementapps (
  app_no   VARCHAR(20)  PRIMARY KEY,
  fromaddr VARCHAR(200) NOT NULL,
  needby   DATE         NOT NULL,
  CONSTRAINT fk_application_placementapp FOREIGN KEY (app_no) REFERENCES applications(app_no),
  CONSTRAINT ck_placementapps_text CHECK (TRIM(fromaddr) <> '')
) ENGINE=InnoDB;

CREATE TABLE repairapps (
  app_no   VARCHAR(20)  PRIMARY KEY,
  propref  VARCHAR(60)  NOT NULL,
  workdesc VARCHAR(500) NOT NULL,
  CONSTRAINT fk_application_repairapp FOREIGN KEY (app_no) REFERENCES applications(app_no),
  CONSTRAINT ck_repairapps_text CHECK (TRIM(propref) <> '' AND TRIM(workdesc) <> '')
) ENGINE=InnoDB;

CREATE TABLE housingunits (
  unit_no  VARCHAR(20)  PRIMARY KEY,
  projcode VARCHAR(12)  NOT NULL,
  address  VARCHAR(200) NOT NULL,
  typecode VARCHAR(3)   NOT NULL,
  floorar  DECIMAL(7,2) NOT NULL,
  capacity SMALLINT     NOT NULL,
  statcode VARCHAR(3)   NOT NULL DEFAULT 'AVL',
  recdate  DATE         NOT NULL,
  CONSTRAINT fk_project_unit   FOREIGN KEY (projcode) REFERENCES projects(projcode),
  CONSTRAINT fk_unittype_unit  FOREIGN KEY (typecode) REFERENCES unittypes(typecode),
  CONSTRAINT fk_unitstat_unit  FOREIGN KEY (statcode) REFERENCES unitstats(statcode),
  CONSTRAINT ck_housingunits_text     CHECK (TRIM(unit_no) <> '' AND TRIM(address) <> ''),
  CONSTRAINT ck_housingunits_ref_format CHECK (REGEXP_LIKE(unit_no, '^HU-[0-9]{5}$', 'c')),       -- e.g. HU-00001
  CONSTRAINT ck_housingunits_floorar  CHECK (floorar  > 0),
  CONSTRAINT ck_housingunits_capacity CHECK (capacity > 0)
) ENGINE=InnoDB;

CREATE TABLE allocations (
  alloc_no VARCHAR(20)  PRIMARY KEY,
  app_no   VARCHAR(20)  NOT NULL,
  unit_no  VARCHAR(20)  NOT NULL,
  allocdt  DATE         NOT NULL,
  statcode VARCHAR(3)   NOT NULL,
  moveindt DATE,
  enddate  DATE,
  remarks  VARCHAR(500),
  CONSTRAINT fk_placementapp_allocation FOREIGN KEY (app_no)   REFERENCES placementapps(app_no),
  CONSTRAINT fk_unit_allocation         FOREIGN KEY (unit_no)  REFERENCES housingunits(unit_no),
  CONSTRAINT fk_allocstat_allocation    FOREIGN KEY (statcode) REFERENCES allocstats(statcode),
  CONSTRAINT ck_allocations_text CHECK (TRIM(alloc_no) <> ''),
  CONSTRAINT ck_allocations_ref_format CHECK (REGEXP_LIKE(alloc_no, '^AL-[0-9]{4}-[0-9]{5}$', 'c')), -- e.g. AL-2026-00001
  CONSTRAINT ck_allocations_movein CHECK (
       (statcode IN ('OCC','END') AND moveindt IS NOT NULL AND moveindt >= allocdt)
    OR (statcode IN ('RSV','CAN') AND moveindt IS NULL)),
  CONSTRAINT ck_allocations_end CHECK (
       (statcode IN ('RSV','OCC') AND enddate IS NULL)
    OR (statcode = 'END' AND enddate IS NOT NULL AND enddate >= moveindt)
    OR (statcode = 'CAN' AND enddate IS NOT NULL AND enddate >= allocdt))
) ENGINE=InnoDB;

CREATE TABLE releases (
  rel_no   VARCHAR(24)  PRIMARY KEY,
  app_no   VARCHAR(20)  NOT NULL,
  reldate  DATE         NOT NULL,
  purpcode VARCHAR(3)   NOT NULL,
  reltype  ENUM('Cash','InKind') NOT NULL,
  remarks  VARCHAR(500),
  CONSTRAINT fk_application_release FOREIGN KEY (app_no)   REFERENCES applications(app_no),
  CONSTRAINT fk_purpose_release     FOREIGN KEY (purpcode) REFERENCES purposes(purpcode),
  CONSTRAINT ck_releases_text CHECK (TRIM(rel_no) <> ''),
  CONSTRAINT ck_releases_ref_format CHECK (REGEXP_LIKE(rel_no, '^RL-[0-9]{4}-[0-9]{6}$', 'c'))     -- e.g. RL-2026-000001
) ENGINE=InnoDB;

CREATE TABLE cashreleases (
  rel_no   VARCHAR(24)   PRIMARY KEY,
  amount   DECIMAL(12,2) NOT NULL,
  modecode VARCHAR(3)    NOT NULL,
  payref   VARCHAR(60)   NOT NULL,
  CONSTRAINT fk_release_cashrelease FOREIGN KEY (rel_no)   REFERENCES releases(rel_no),
  CONSTRAINT fk_paymode_cashrelease FOREIGN KEY (modecode) REFERENCES paymodes(modecode),
  CONSTRAINT ck_cashreleases_amount CHECK (amount > 0),
  CONSTRAINT ck_cashreleases_payref CHECK (TRIM(payref) <> '')
) ENGINE=InnoDB;

CREATE TABLE inkindreleases (
  rel_no   VARCHAR(24)   PRIMARY KEY,
  itemcode VARCHAR(16)   NOT NULL,
  qty      DECIMAL(10,2) NOT NULL,
  CONSTRAINT fk_release_inkindrelease FOREIGN KEY (rel_no)   REFERENCES releases(rel_no),
  CONSTRAINT fk_item_inkindrelease    FOREIGN KEY (itemcode) REFERENCES items(itemcode),
  CONSTRAINT ck_inkindreleases_qty CHECK (qty > 0)
) ENGINE=InnoDB;

-- Indexes
CREATE INDEX ix_households_name    ON households(rep_last, rep_frst, hh_no);
CREATE INDEX ix_applications_date  ON applications(appdate, app_no);
CREATE INDEX ix_allocations_unit   ON allocations(unit_no, allocdt);
CREATE INDEX ix_allocations_newest ON allocations(allocdt, alloc_no);
CREATE INDEX ix_releases_newest    ON releases(reldate, rel_no);

-- Reference data and migrated records
START TRANSACTION;
INSERT INTO appstats (statcode,statname,statdesc,active) VALUES
 ('SUB','Submitted',  'Application received and awaiting review', 1),
 ('URV','UnderReview','Application is being evaluated by staff', 1),
 ('APR','Approved',   'Application approved; assistance may be provided', 1),
 ('REJ','Rejected',   'Application rejected after review', 1),
 ('WDR','Withdrawn',  'Application withdrawn by the household', 1);

INSERT INTO unittypes (typecode,typename,typedesc,active) VALUES
 ('DET','Detached', 'Single house standing on its own lot', 1),
 ('ROW','Rowhouse', 'House sharing side walls with neighboring units', 1),
 ('APT','Apartment','Unit inside a multi-unit residential building', 1);

INSERT INTO unitstats (statcode,statname,statdesc,active) VALUES
 ('AVL','Available',  'Ready to be reserved for a household', 1),
 ('RSV','Reserved',   'Held for an approved household that has not yet moved in', 1),
 ('OCC','Occupied',   'Currently occupied by a household', 1),
 ('MNT','Maintenance','Temporarily unavailable because of repair or maintenance', 1),
 ('RET','Retired',    'Permanently removed from the housing inventory', 1);

INSERT INTO allocstats (statcode,statname,statdesc,active) VALUES
 ('RSV','Reserved','Unit held for the household before move-in', 1),
 ('OCC','Occupied','Household has moved in', 1),
 ('END','Ended',   'Household has moved out and the allocation is closed', 1),
 ('CAN','Canceled','Reservation canceled before move-in', 1);

INSERT INTO purposes (purpcode,purpname,purpdesc,active) VALUES
 ('HSP','HousingSupport','Assistance that supports housing placement or occupancy', 1),
 ('SUP','Supplementary', 'Additional assistance given alongside the main support', 1);

INSERT INTO paymodes (modecode,modename,modedesc,active) VALUES
 ('CSH','Cash',        'Paid in physical cash', 1),
 ('BNK','BankTransfer','Transferred to the recipient''s bank account', 1),
 ('CHK','Check',       'Paid by check', 1);
INSERT INTO barangays (brgycode, brgyname) VALUES
('BG01', 'San Isidro'),
('BG02', 'Maligaya'),
('BG03', 'Bagong Pag-asa'),
('BG04', 'Santa Elena'),
('BG05', 'Mabini'),
('BG06', 'Pulo Verde'),
('BG07', 'San Rafael'),
('BG08', 'Masagana');

INSERT INTO projects (projcode, projname, brgycode) VALUES
('PR01', 'Narra Homes', 'BG02'),
('PR02', 'Masinop Residences', 'BG04'),
('PR03', 'Pag-asa Community', 'BG06'),
('PR04', 'Silangan Housing', 'BG07');

INSERT INTO items (itemcode, itemname, measure) VALUES
('IT01', 'Corrugated roofing sheets', 'sheet'),
('IT02', 'Plywood panels', 'panel'),
('IT03', 'Cement bags', 'bag'),
('IT04', 'Assorted fastening supplies', 'pack'),
('IT05', 'Household food package', 'package'),
('IT06', 'Basic hygiene kit', 'kit'),
('IT07', 'Sleeping mat', 'piece'),
('IT08', 'Household storage container', 'piece');

INSERT INTO households (hh_no, rep_last, rep_frst, address, brgycode, hhsize, income, incdate, phone, regdate) VALUES
('HH-00001', 'Mendoza', 'Nathaniel', 'Block 8 Lot 3, Kalayaan Avenue', 'BG05', 1, 0, '2026-10-20', NULL, '2024-10-18'),
('HH-00002', 'Flores', 'Rowena', '29 Mabini Street', 'BG01', 4, 12500, '2026-08-11', NULL, '2024-08-24'),
('HH-00003', 'Valdez', 'Manuel', 'Block 12 Lot 5, Kalayaan Avenue', 'BG01', 5, 6500, '2026-08-06', NULL, '2024-08-04'),
('HH-00004', 'Lim', 'Patricia', '256 Sampaguita Lane', 'BG07', 4, 3750, '2026-10-20', NULL, '2024-09-17'),
('HH-00005', 'Castillo', 'Rowena', 'Block 9 Lot 28, Narra Street', 'BG05', 6, 13500, '2026-09-13', NULL, '2024-08-19'),
('HH-00006', 'Estrada', 'Lourdes', '250 Santol Street', 'BG06', 3, NULL, NULL, NULL, '2024-07-18'),
('HH-00007', 'Bernardo', 'Liza', '77 Sampaguita Lane', 'BG01', 5, 11000, '2026-08-23', NULL, '2024-09-14'),
('HH-00008', 'Francisco', 'Ricardo', '144 Rosal Street', 'BG02', 1, 7000, '2026-09-14', NULL, '2024-06-07'),
('HH-00009', 'Abad', 'Grace', 'Purok 4, Rosal Street', 'BG06', 6, 12000, '2026-10-13', NULL, '2024-08-13'),
('HH-00010', 'Villanueva', 'Carlo', 'Purok 2, Ilang-Ilang Lane', 'BG01', 8, 0, '2026-11-01', NULL, '2024-09-08'),
('HH-00011', 'Francisco', 'Rowena', 'Block 16 Lot 25, Ilang-Ilang Lane', 'BG03', 3, 18000, '2026-08-28', NULL, '2024-08-09'),
('HH-00012', 'Rosales', 'Janice', '236 Narra Street', 'BG01', 2, 18000, '2026-11-02', NULL, '2024-06-02'),
('HH-00013', 'Tuazon', 'Michael', 'Block 9 Lot 13, Kalayaan Avenue', 'BG02', 6, 12000, '2026-09-28', NULL, '2024-09-05'),
('HH-00014', 'Garcia', 'Rosario', 'Purok 3, Molave Road', 'BG07', 8, NULL, NULL, NULL, '2024-09-21'),
('HH-00015', 'Mercado', 'Antonio', 'Block 4 Lot 20, Santol Street', 'BG08', 4, 10500, '2026-08-16', NULL, '2024-08-04'),
('HH-00016', 'Marquez', 'Jocelyn', 'Block 16 Lot 13, Narra Street', 'BG04', 5, 26500, '2026-09-12', NULL, '2024-07-17'),
('HH-00017', 'Soriano', 'Angelica', '277 Kalayaan Avenue', 'BG02', 1, 18000, '2026-08-30', NULL, '2024-06-04'),
('HH-00018', 'Alcantara', 'Ricardo', 'Purok 7, Narra Street', 'BG06', 2, 10750, '2026-09-20', NULL, '2024-09-06'),
('HH-00019', 'Alcantara', 'Janice', 'Purok 3, Kalayaan Avenue', 'BG02', 3, NULL, NULL, NULL, '2024-09-01'),
('HH-00020', 'Domingo', 'Rosario', '186 Ilang-Ilang Lane', 'BG01', 5, 15000, '2026-10-22', NULL, '2024-10-27'),
('HH-00021', 'Tolentino', 'Elena', 'Block 16 Lot 23, Rosal Street', 'BG02', 6, 18000, '2026-09-20', NULL, '2024-07-20'),
('HH-00022', 'Mendoza', 'Elena', 'Block 4 Lot 16, Narra Street', 'BG06', 3, 4000, '2026-09-07', NULL, '2024-09-10'),
('HH-00023', 'Aquino', 'Ana Marie', 'Purok 1, Mabini Street', 'BG08', 3, 0, '2026-08-16', NULL, '2024-07-25'),
('HH-00024', 'Soriano', 'Rowena', 'Block 8 Lot 10, Kalayaan Avenue', 'BG02', 4, 26500, '2026-10-05', NULL, '2024-07-22'),
('HH-00025', 'Castillo', 'Ana Marie', '86 Rosal Street', 'BG02', 5, 7000, '2026-09-25', NULL, '2024-09-30'),
('HH-00026', 'Abad', 'Rosario', '133 Santol Street', 'BG02', 6, NULL, NULL, NULL, '2024-08-19'),
('HH-00027', 'Francisco', 'Maria Teresa', 'Purok 6, Talisay Road', 'BG06', 7, 13500, '2026-09-21', NULL, '2024-09-19'),
('HH-00028', 'Ocampo', 'Jennifer', 'Purok 2, Santol Street', 'BG01', 3, 15000, '2026-09-16', NULL, '2024-07-12'),
('HH-00029', 'Mendoza', 'Rosario', 'Block 3 Lot 17, Ilang-Ilang Lane', 'BG01', 5, 26500, '2026-09-11', NULL, '2024-05-26'),
('HH-00030', 'Castillo', 'Alfredo', 'Purok 3, Mabini Street', 'BG05', 5, 6750, '2026-08-12', NULL, '2024-09-23'),
('HH-00031', 'Ramos', 'Manuel', '46 Acacia Street', 'BG04', 5, 6500, '2026-08-10', NULL, '2024-07-11'),
('HH-00032', 'Mercado', 'Vilma', '183 Rosal Street', 'BG01', 7, NULL, NULL, NULL, '2024-07-26'),
('HH-00033', 'Ignacio', 'Maricel', 'Purok 2, Narra Street', 'BG05', 7, 12500, '2026-10-02', NULL, '2024-07-26'),
('HH-00034', 'Marquez', 'Antonio', '174 Kalayaan Avenue', 'BG05', 5, 4800, '2026-10-22', NULL, '2024-10-19'),
('HH-00035', 'Castillo', 'Diana', '275 Sampaguita Lane', 'BG08', 3, 11000, '2026-10-14', NULL, '2024-06-03'),
('HH-00036', 'Rosales', 'Michael', 'Block 2 Lot 8, Rosal Street', 'BG01', 7, 7800, '2026-10-30', NULL, '2024-09-09'),
('HH-00037', 'Villanueva', 'Vilma', '214 Acacia Street', 'BG04', 5, 4800, '2026-09-18', NULL, '2024-08-03'),
('HH-00038', 'Soriano', 'Emmanuel', '167 Rosal Street', 'BG04', 5, 6500, '2026-09-08', NULL, '2024-07-10'),
('HH-00039', 'Velasco', 'Maricel', 'Block 2 Lot 19, Kalayaan Avenue', 'BG02', 7, 10500, '2026-10-04', NULL, '2024-05-31'),
('HH-00040', 'Mercado', 'Carmela', 'Block 9 Lot 5, Molave Road', 'BG05', 3, 9250, '2026-09-06', NULL, '2024-09-30'),
('HH-00041', 'Alcantara', 'Renato', 'Purok 1, Santol Street', 'BG06', 5, NULL, NULL, NULL, '2024-06-20'),
('HH-00042', 'Mercado', 'Arnel', 'Block 9 Lot 17, Kalayaan Avenue', 'BG02', 5, 6500, '2026-09-29', NULL, '2024-10-13'),
('HH-00043', 'Velasco', 'Jocelyn', 'Block 2 Lot 17, Ilang-Ilang Lane', 'BG07', 3, 10500, '2026-08-24', NULL, '2024-08-14'),
('HH-00044', 'Mendoza', 'Noel', 'Purok 5, Rosal Street', 'BG07', 3, 0, '2026-08-30', NULL, '2024-09-03'),
('HH-00045', 'Salazar', 'Rafael', '157 Talisay Road', 'BG03', 1, 18500, '2026-08-19', NULL, '2024-10-06'),
('HH-00046', 'Serrano', 'Manuel', 'Purok 5, Kalayaan Avenue', 'BG02', 4, 12250, '2026-10-18', NULL, '2024-10-04'),
('HH-00047', 'Alcantara', 'Marites', 'Block 4 Lot 8, Molave Road', 'BG08', 7, 6750, '2026-08-08', NULL, '2024-07-01'),
('HH-00048', 'Francisco', 'Marites', '265 Rosal Street', 'BG05', 4, 15250, '2026-09-05', NULL, '2024-08-27'),
('HH-00049', 'Aguilar', 'Roberto', 'Block 16 Lot 12, Mabini Street', 'BG03', 5, 22000, '2026-10-11', NULL, '2024-08-17'),
('HH-00050', 'Castillo', 'Carmela', 'Block 4 Lot 7, Talisay Road', 'BG03', 2, 15000, '2026-08-25', NULL, '2024-07-19'),
('HH-00051', 'Lorenzo', 'Joel', 'Purok 4, Rosal Street', 'BG01', 5, 18500, '2026-08-23', NULL, '2024-05-29'),
('HH-00052', 'De Leon', 'Lourdes', '286 Sampaguita Lane', 'BG04', 3, 26750, '2026-09-20', NULL, '2024-06-23'),
('HH-00053', 'Aquino', 'Ruth', 'Purok 6, Narra Street', 'BG03', 3, 7800, '2026-08-18', NULL, '2024-09-23'),
('HH-00054', 'Bernardo', 'Maria Teresa', '192 Molave Road', 'BG04', 3, 10500, '2026-09-09', NULL, '2024-06-15'),
('HH-00055', 'Mendoza', 'Elena', 'Purok 6, Sampaguita Lane', 'BG02', 1, 18500, '2026-09-09', NULL, '2024-10-29'),
('HH-00056', 'Mercado', 'Ruth', '30 Molave Road', 'BG02', 3, 18000, '2026-08-06', NULL, '2024-09-12'),
('HH-00057', 'Ramos', 'Rafael', 'Purok 5, Ilang-Ilang Lane', 'BG03', 1, NULL, NULL, NULL, '2024-08-21'),
('HH-00058', 'Reyes', 'Rolando', '15 Talisay Road', 'BG03', 6, 7800, '2026-10-25', NULL, '2024-09-17'),
('HH-00059', 'Ramos', 'Diana', '226 Mabini Street', 'BG01', 2, 11000, '2026-08-28', NULL, '2024-10-04'),
('HH-00060', 'Aguilar', 'Cecilia', 'Purok 7, Sampaguita Lane', 'BG02', 4, 13500, '2026-10-25', NULL, '2024-07-04'),
('HH-00061', 'Salazar', 'Jennifer', 'Block 6 Lot 16, Ilang-Ilang Lane', 'BG01', 4, NULL, NULL, NULL, '2024-07-21'),
('HH-00062', 'Ocampo', 'Nathaniel', 'Block 8 Lot 12, Rosal Street', 'BG01', 7, 22000, '2026-09-03', NULL, '2024-10-01'),
('HH-00063', 'Navarro', 'Francis', 'Purok 4, Rosal Street', 'BG02', 6, 6750, '2026-08-10', NULL, '2024-06-13'),
('HH-00064', 'Navarro', 'Michelle', 'Purok 6, Ilang-Ilang Lane', 'BG02', 2, 18000, '2026-10-21', NULL, '2024-09-19'),
('HH-00065', 'Manalo', 'Ruth', 'Purok 2, Kalayaan Avenue', 'BG07', 4, 0, '2026-09-01', NULL, '2024-10-24'),
('HH-00066', 'Navarro', 'Liza', 'Purok 3, Narra Street', 'BG01', 5, 15250, '2026-08-15', NULL, '2024-10-01'),
('HH-00067', 'Mendoza', 'Gabriel', 'Purok 6, Rosal Street', 'BG01', 6, 10750, '2026-08-27', NULL, '2024-09-08'),
('HH-00068', 'Abad', 'Elena', 'Block 6 Lot 28, Kalayaan Avenue', 'BG04', 3, 27000, '2026-11-02', NULL, '2024-07-12'),
('HH-00069', 'Lorenzo', 'Manuel', 'Block 8 Lot 2, Santol Street', 'BG06', 2, 9000, '2026-10-29', NULL, '2024-05-27'),
('HH-00070', 'Aquino', 'Maricel', '242 Santol Street', 'BG02', 3, 10500, '2026-08-09', NULL, '2024-07-03'),
('HH-00071', 'Tan', 'Rowena', '213 Mabini Street', 'BG07', 5, 22000, '2026-09-07', NULL, '2024-06-21'),
('HH-00072', 'Bautista', 'Lourdes', 'Purok 3, Rosal Street', 'BG05', 3, 3750, '2026-09-16', NULL, '2024-05-31'),
('HH-00073', 'Tuazon', 'Noel', '232 Ilang-Ilang Lane', 'BG06', 4, 22500, '2026-09-27', NULL, '2024-09-26'),
('HH-00074', 'Mercado', 'Manuel', 'Block 2 Lot 15, Molave Road', 'BG01', 4, 18000, '2026-10-16', NULL, '2024-08-15'),
('HH-00075', 'Tolentino', 'Sheryl', 'Block 4 Lot 14, Acacia Street', 'BG01', 6, 15250, '2026-08-07', NULL, '2024-10-12'),
('HH-00076', 'Tuazon', 'Rafael', 'Purok 3, Talisay Road', 'BG03', 3, NULL, NULL, NULL, '2024-10-29'),
('HH-00077', 'Navarro', 'Gabriel', 'Purok 2, Narra Street', 'BG01', 5, 26500, '2026-10-31', NULL, '2024-10-27'),
('HH-00078', 'Aquino', 'Diana', 'Block 3 Lot 16, Talisay Road', 'BG06', 6, 9000, '2026-09-02', NULL, '2024-10-17'),
('HH-00079', 'Tuazon', 'Carmela', 'Block 7 Lot 1, Narra Street', 'BG01', 3, 5050, '2026-11-03', NULL, '2024-06-28'),
('HH-00080', 'Bernardo', 'Rosario', 'Block 11 Lot 13, Mabini Street', 'BG03', 5, 0, '2026-10-14', NULL, '2024-07-16'),
('HH-00081', 'Lim', 'Marites', 'Block 16 Lot 9, Sampaguita Lane', 'BG06', 2, 18000, '2026-11-01', NULL, '2024-08-30'),
('HH-00082', 'Pineda', 'Alfredo', 'Purok 1, Narra Street', 'BG01', 2, NULL, NULL, NULL, '2024-06-21'),
('HH-00083', 'Domingo', 'Ruth', '37 Molave Road', 'BG07', 4, 26750, '2026-10-04', NULL, '2024-09-08'),
('HH-00084', 'Rosales', 'Catherine', 'Block 5 Lot 26, Ilang-Ilang Lane', 'BG02', 5, 18000, '2026-09-09', NULL, '2024-08-01'),
('HH-00085', 'Aquino', 'Gabriel', 'Purok 7, Molave Road', 'BG02', 8, 26500, '2026-08-19', NULL, '2024-10-11'),
('HH-00086', 'Bautista', 'Gabriel', 'Purok 1, Ilang-Ilang Lane', 'BG04', 4, 12500, '2026-10-16', NULL, '2024-06-22'),
('HH-00087', 'Valdez', 'Roberto', 'Block 6 Lot 7, Santol Street', 'BG01', 5, 10500, '2026-09-01', NULL, '2024-06-09'),
('HH-00088', 'Alcantara', 'Manuel', '186 Narra Street', 'BG01', 7, 13500, '2026-08-07', NULL, '2024-10-22'),
('HH-00089', 'Lim', 'Marites', 'Purok 6, Santol Street', 'BG02', 4, 3500, '2026-08-27', NULL, '2024-06-18'),
('HH-00090', 'Tan', 'Grace', 'Block 4 Lot 11, Ilang-Ilang Lane', 'BG01', 2, 13500, '2026-10-19', NULL, '2024-06-16'),
('HH-00091', 'Soriano', 'Ma. Cristina', 'Purok 3, Rosal Street', 'BG06', 3, 0, '2026-08-12', NULL, '2024-06-18'),
('HH-00092', 'Lorenzo', 'Emmanuel', '195 Rosal Street', 'BG04', 4, 4800, '2026-08-08', NULL, '2024-08-30'),
('HH-00093', 'Aguilar', 'Victor', 'Block 5 Lot 18, Kalayaan Avenue', 'BG02', 5, 6500, '2026-08-26', NULL, '2024-06-18'),
('HH-00094', 'Navarro', 'Renato', 'Purok 1, Talisay Road', 'BG08', 1, NULL, NULL, NULL, '2024-10-26'),
('HH-00095', 'Estrada', 'Maria Teresa', 'Block 6 Lot 24, Rosal Street', 'BG02', 4, 12250, '2026-10-01', NULL, '2024-08-08'),
('HH-00096', 'Alcantara', 'Lourdes', 'Block 2 Lot 15, Ilang-Ilang Lane', 'BG04', 4, 4800, '2026-11-02', NULL, '2024-08-17'),
('HH-00097', 'Tuazon', 'Rafael', 'Block 15 Lot 23, Rosal Street', 'BG03', 3, 12000, '2026-08-25', NULL, '2024-08-27'),
('HH-00098', 'Velasco', 'Lourdes', 'Purok 6, Molave Road', 'BG02', 6, 15000, '2026-10-07', NULL, '2024-09-03'),
('HH-00099', 'Tan', 'Jose', '53 Santol Street', 'BG04', 4, 3500, '2026-08-30', NULL, '2024-09-05'),
('HH-00100', 'Reyes', 'Eduardo', '119 Talisay Road', 'BG01', 3, 10500, '2026-08-19', NULL, '2024-07-13');

INSERT INTO households (hh_no, rep_last, rep_frst, address, brgycode, hhsize, income, incdate, phone, regdate) VALUES
('HH-00101', 'Abad', 'Maria Teresa', 'Purok 6, Kalayaan Avenue', 'BG04', 4, 18000, '2026-10-26', NULL, '2024-08-24'),
('HH-00102', 'Serrano', 'Ernesto', 'Block 9 Lot 6, Narra Street', 'BG03', 3, 22500, '2026-09-03', NULL, '2024-06-08'),
('HH-00103', 'Serrano', 'Catherine', 'Purok 1, Ilang-Ilang Lane', 'BG08', 4, 5050, '2026-08-15', NULL, '2024-06-06'),
('HH-00104', 'Manalo', 'Joel', 'Purok 1, Ilang-Ilang Lane', 'BG04', 3, 9000, '2026-08-24', NULL, '2024-08-01'),
('HH-00105', 'Francisco', 'Carmela', '85 Kalayaan Avenue', 'BG04', 1, 5050, '2026-08-19', NULL, '2024-05-25'),
('HH-00106', 'Valdez', 'Elena', 'Block 16 Lot 22, Rosal Street', 'BG01', 4, 15000, '2026-10-25', NULL, '2024-09-26'),
('HH-00107', 'Tolentino', 'Joel', '213 Molave Road', 'BG07', 2, 13500, '2026-09-03', NULL, '2024-06-06'),
('HH-00108', 'Salazar', 'Jocelyn', 'Purok 6, Molave Road', 'BG08', 6, 7000, '2026-09-29', NULL, '2024-10-21'),
('HH-00109', 'Manalo', 'Diana', 'Purok 5, Mabini Street', 'BG04', 6, 4800, '2026-10-07', NULL, '2024-10-17'),
('HH-00110', 'Lorenzo', 'Alfredo', '254 Molave Road', 'BG02', 7, 7000, '2026-10-20', NULL, '2024-09-15'),
('HH-00111', 'Alcantara', 'Emmanuel', '21 Molave Road', 'BG02', 3, 6500, '2026-09-27', NULL, '2024-08-03'),
('HH-00112', 'Soriano', 'Grace', '133 Ilang-Ilang Lane', 'BG01', 5, 9000, '2026-09-04', NULL, '2024-08-14'),
('HH-00113', 'Ramos', 'Ana Marie', 'Block 2 Lot 18, Mabini Street', 'BG07', 2, 12000, '2026-09-29', NULL, '2024-10-26'),
('HH-00114', 'Ignacio', 'Ruth', 'Purok 5, Santol Street', 'BG02', 7, 4800, '2026-10-01', NULL, '2024-10-16'),
('HH-00115', 'De Leon', 'Liza', 'Purok 2, Molave Road', 'BG05', 5, 6500, '2026-09-14', NULL, '2024-06-15'),
('HH-00116', 'Soriano', 'Ma. Cristina', 'Purok 6, Mabini Street', 'BG05', 2, 0, '2026-08-30', NULL, '2024-10-01'),
('HH-00117', 'Serrano', 'Vilma', '165 Molave Road', 'BG01', 6, 4000, '2026-10-24', NULL, '2024-08-17'),
('HH-00118', 'Marquez', 'Arnel', 'Purok 4, Santol Street', 'BG01', 3, 5050, '2026-09-20', NULL, '2024-09-19'),
('HH-00119', 'Rosales', 'Catherine', 'Block 6 Lot 23, Kalayaan Avenue', 'BG02', 3, 12000, '2026-10-24', NULL, '2024-08-26'),
('HH-00120', 'Tolentino', 'Lourdes', 'Block 1 Lot 13, Kalayaan Avenue', 'BG02', 4, 9500, '2026-09-07', NULL, '2024-08-06'),
('HH-00121', 'Ocampo', 'Grace', 'Block 9 Lot 21, Mabini Street', 'BG02', 1, 0, '2026-10-03', NULL, '2024-06-29'),
('HH-00122', 'Abad', 'Rogelio', 'Block 10 Lot 28, Ilang-Ilang Lane', 'BG05', 5, 13750, '2026-09-30', NULL, '2024-10-26'),
('HH-00123', 'Reyes', 'Vilma', 'Block 15 Lot 25, Talisay Road', 'BG03', 5, 8050, '2026-10-24', NULL, '2024-06-08'),
('HH-00124', 'Mendoza', 'Ernesto', 'Block 5 Lot 18, Kalayaan Avenue', 'BG02', 4, 12000, '2026-10-21', NULL, '2024-09-06'),
('HH-00125', 'Velasco', 'Antonio', 'Block 1 Lot 3, Talisay Road', 'BG04', 3, 4000, '2026-09-07', NULL, '2024-10-25'),
('HH-00126', 'Garcia', 'Maricel', '81 Ilang-Ilang Lane', 'BG02', 5, 12000, '2026-10-21', NULL, '2024-10-11'),
('HH-00127', 'Alcantara', 'Liza', 'Block 10 Lot 9, Kalayaan Avenue', 'BG01', 4, 8300, '2026-09-04', NULL, '2024-06-25'),
('HH-00128', 'Bautista', 'Michelle', '119 Talisay Road', 'BG02', 4, 10750, '2026-09-04', NULL, '2024-08-07'),
('HH-00129', 'Domingo', 'Marvin', '177 Talisay Road', 'BG01', 5, NULL, NULL, NULL, '2024-05-25'),
('HH-00130', 'Marquez', 'Michael', '42 Talisay Road', 'BG06', 1, NULL, NULL, NULL, '2024-08-20'),
('HH-00131', 'Pascual', 'Jennifer', 'Purok 5, Ilang-Ilang Lane', 'BG02', 4, 18000, '2026-09-13', NULL, '2024-09-15'),
('HH-00132', 'Pineda', 'Vilma', 'Purok 1, Rosal Street', 'BG03', 5, 5050, '2026-10-11', NULL, '2024-07-23'),
('HH-00133', 'Aguilar', 'Rosario', '232 Santol Street', 'BG01', 4, 5050, '2026-11-03', NULL, '2024-08-24'),
('HH-00134', 'Santos', 'Angelica', 'Block 16 Lot 6, Mabini Street', 'BG04', 3, 0, '2026-09-01', NULL, '2024-10-22'),
('HH-00135', 'Castillo', 'Diana', '20 Rosal Street', 'BG03', 4, 4000, '2026-09-15', NULL, '2024-06-18'),
('HH-00136', 'Tolentino', 'Rowena', 'Purok 6, Rosal Street', 'BG03', 3, 13500, '2026-09-18', NULL, '2024-06-05'),
('HH-00137', 'Serrano', 'Nathaniel', 'Block 13 Lot 24, Acacia Street', 'BG01', 5, 9500, '2026-09-19', NULL, '2024-10-06'),
('HH-00138', 'Garcia', 'Marites', '114 Ilang-Ilang Lane', 'BG04', 6, 0, '2026-09-30', NULL, '2024-08-11'),
('HH-00139', 'Rosales', 'Joel', 'Block 8 Lot 22, Talisay Road', 'BG02', 8, 26500, '2026-10-01', NULL, '2024-10-01'),
('HH-00140', 'Salazar', 'Marvin', '43 Santol Street', 'BG01', 2, 27000, '2026-10-02', NULL, '2024-09-11'),
('HH-00141', 'Cabrera', 'Francis', 'Purok 3, Molave Road', 'BG04', 5, 22000, '2026-09-27', NULL, '2024-10-10'),
('HH-00142', 'Alcantara', 'Rogelio', 'Purok 3, Ilang-Ilang Lane', 'BG04', 6, 3500, '2026-11-01', NULL, '2024-09-07'),
('HH-00143', 'Ramos', 'Arnel', 'Block 1 Lot 6, Talisay Road', 'BG03', 3, 6500, '2026-10-18', NULL, '2024-10-04'),
('HH-00144', 'Salazar', 'Ernesto', '39 Ilang-Ilang Lane', 'BG03', 5, 7800, '2026-08-27', NULL, '2024-07-31'),
('HH-00145', 'Serrano', 'Jose', 'Purok 4, Talisay Road', 'BG05', 2, 0, '2026-09-06', NULL, '2024-10-07'),
('HH-00146', 'Estrada', 'Rowena', 'Block 7 Lot 26, Acacia Street', 'BG04', 8, 3500, '2026-10-13', NULL, '2024-09-02'),
('HH-00147', 'Lim', 'Ana Marie', 'Block 5 Lot 9, Santol Street', 'BG01', 2, 26500, '2026-10-01', NULL, '2024-10-13'),
('HH-00148', 'Domingo', 'Evelyn', '122 Molave Road', 'BG02', 4, 5050, '2026-08-18', NULL, '2024-08-27'),
('HH-00149', 'Tuazon', 'Marites', '202 Kalayaan Avenue', 'BG04', 7, 3500, '2026-08-06', NULL, '2024-10-01'),
('HH-00150', 'Mercado', 'Danilo', 'Block 11 Lot 16, Ilang-Ilang Lane', 'BG01', 5, 3500, '2026-10-05', NULL, '2024-06-12'),
('HH-00151', 'Aquino', 'Elena', '12 Sampaguita Lane', 'BG02', 5, 10500, '2026-10-29', NULL, '2024-06-22'),
('HH-00152', 'Bernardo', 'Francis', 'Purok 3, Ilang-Ilang Lane', 'BG01', 2, 3750, '2026-10-05', NULL, '2024-09-04'),
('HH-00153', 'Bautista', 'Danilo', 'Block 4 Lot 4, Santol Street', 'BG01', 7, 13500, '2026-08-18', NULL, '2024-05-26'),
('HH-00154', 'Abad', 'Diana', 'Purok 4, Kalayaan Avenue', 'BG04', 6, 13500, '2026-09-17', NULL, '2024-09-12'),
('HH-00155', 'Abad', 'Elena', '118 Rosal Street', 'BG02', 2, 4800, '2026-09-28', NULL, '2024-10-07'),
('HH-00156', 'Garcia', 'Antonio', '29 Acacia Street', 'BG01', 3, 15500, '2026-08-26', NULL, '2024-08-20'),
('HH-00157', 'Manalo', 'Rolando', 'Block 15 Lot 24, Kalayaan Avenue', 'BG01', 4, 11000, '2026-09-13', NULL, '2024-07-02'),
('HH-00158', 'Salazar', 'Marites', 'Block 8 Lot 10, Sampaguita Lane', 'BG02', 1, 0, '2026-10-29', NULL, '2024-10-26'),
('HH-00159', 'Lim', 'Lourdes', 'Purok 4, Santol Street', 'BG02', 5, 10500, '2026-08-24', NULL, '2024-07-03'),
('HH-00160', 'Santos', 'Patricia', 'Purok 3, Santol Street', 'BG03', 3, 18000, '2026-10-29', NULL, '2024-08-30'),
('HH-00161', 'Domingo', 'Alfredo', '72 Molave Road', 'BG05', 2, 15000, '2026-10-23', NULL, '2024-08-28'),
('HH-00162', 'Pascual', 'Angelica', 'Block 1 Lot 15, Rosal Street', 'BG06', 4, 26750, '2026-10-23', NULL, '2024-09-29'),
('HH-00163', 'Velasco', 'Rowena', 'Block 4 Lot 5, Talisay Road', 'BG05', 3, 0, '2026-09-06', NULL, '2024-07-30'),
('HH-00164', 'Aquino', 'Carmela', 'Purok 5, Narra Street', 'BG05', 5, 12500, '2026-09-24', NULL, '2024-06-17'),
('HH-00165', 'Castillo', 'Sheryl', 'Block 7 Lot 16, Acacia Street', 'BG06', 1, 6500, '2026-10-20', NULL, '2024-08-05'),
('HH-00166', 'Mendoza', 'Noel', 'Purok 1, Mabini Street', 'BG03', 4, 15500, '2026-10-31', NULL, '2024-10-22'),
('HH-00167', 'Domingo', 'Gabriel', 'Purok 7, Santol Street', 'BG08', 3, 10500, '2026-10-16', NULL, '2024-07-19'),
('HH-00168', 'Lorenzo', 'Maria Teresa', '266 Talisay Road', 'BG07', 6, 4800, '2026-08-05', NULL, '2024-07-18'),
('HH-00169', 'Estrada', 'Rafael', 'Purok 3, Talisay Road', 'BG01', 5, 0, '2026-10-09', NULL, '2024-07-24'),
('HH-00170', 'Santos', 'Jocelyn', 'Purok 2, Narra Street', 'BG04', 2, 13500, '2026-10-05', NULL, '2024-10-27'),
('HH-00171', 'Ramos', 'Leonardo', '9 Mabini Street', 'BG05', 4, 12000, '2026-09-04', NULL, '2024-10-05'),
('HH-00172', 'Tuazon', 'Rolando', 'Block 5 Lot 17, Kalayaan Avenue', 'BG03', 2, 0, '2026-10-29', NULL, '2024-08-17'),
('HH-00173', 'Garcia', 'Leonardo', 'Purok 4, Kalayaan Avenue', 'BG04', 7, 10500, '2026-09-12', NULL, '2024-09-17'),
('HH-00174', 'Rosales', 'Maria Teresa', 'Purok 2, Santol Street', 'BG02', 4, 22000, '2026-10-19', NULL, '2024-06-10'),
('HH-00175', 'Soriano', 'Rosario', '108 Mabini Street', 'BG02', 5, 5300, '2026-08-06', NULL, '2024-07-17'),
('HH-00176', 'Navarro', 'Evelyn', 'Block 12 Lot 4, Rosal Street', 'BG01', 3, 18000, '2026-09-07', NULL, '2024-09-21'),
('HH-00177', 'De Leon', 'Rosario', 'Block 7 Lot 10, Mabini Street', 'BG02', 7, 15500, '2026-08-31', NULL, '2024-07-18'),
('HH-00178', 'Tuazon', 'Maria Teresa', '260 Narra Street', 'BG02', 4, 15000, '2026-10-23', NULL, '2024-10-16'),
('HH-00179', 'Estrada', 'Grace', 'Purok 2, Kalayaan Avenue', 'BG06', 4, 3750, '2026-08-07', NULL, '2024-06-16'),
('HH-00180', 'Salazar', 'Joel', 'Purok 4, Rosal Street', 'BG01', 3, 0, '2026-09-24', NULL, '2024-09-30'),
('HH-00181', 'Pascual', 'Ma. Cristina', 'Block 9 Lot 26, Mabini Street', 'BG04', 4, 0, '2026-10-01', NULL, '2024-10-17'),
('HH-00182', 'De Leon', 'Francis', '112 Molave Road', 'BG07', 5, 22500, '2026-09-27', NULL, '2024-08-16'),
('HH-00183', 'Lim', 'Arnel', 'Purok 7, Kalayaan Avenue', 'BG05', 6, 10500, '2026-10-25', NULL, '2024-06-09'),
('HH-00184', 'Lorenzo', 'Ernesto', 'Block 4 Lot 24, Ilang-Ilang Lane', 'BG01', 6, 15500, '2026-09-20', NULL, '2024-06-13'),
('HH-00185', 'Navarro', 'Rowena', 'Block 4 Lot 14, Narra Street', 'BG05', 4, 22000, '2026-09-01', NULL, '2024-06-11'),
('HH-00186', 'Pineda', 'Angelica', 'Purok 7, Molave Road', 'BG01', 4, 15000, '2026-09-30', NULL, '2024-06-06'),
('HH-00187', 'Manalo', 'Liza', 'Block 11 Lot 1, Kalayaan Avenue', 'BG02', 4, NULL, NULL, NULL, '2024-10-16'),
('HH-00188', 'Rosales', 'Patricia', 'Block 12 Lot 23, Kalayaan Avenue', 'BG05', 3, NULL, NULL, NULL, '2024-09-04'),
('HH-00189', 'Bautista', 'Diana', 'Block 7 Lot 24, Kalayaan Avenue', 'BG03', 4, 26500, '2026-10-02', NULL, '2024-09-05'),
('HH-00190', 'Castillo', 'Manuel', 'Block 14 Lot 19, Santol Street', 'BG06', 2, 3500, '2026-09-27', NULL, '2024-10-03'),
('HH-00191', 'Villanueva', 'Ernesto', 'Block 2 Lot 1, Santol Street', 'BG04', 6, 12000, '2026-10-20', NULL, '2024-06-11'),
('HH-00192', 'Dela Cruz', 'Maria Teresa', 'Purok 1, Ilang-Ilang Lane', 'BG05', 6, 12500, '2026-10-02', NULL, '2024-07-16'),
('HH-00193', 'Velasco', 'Michael', 'Block 2 Lot 7, Mabini Street', 'BG08', 3, 9000, '2026-10-09', NULL, '2024-10-22'),
('HH-00194', 'Mercado', 'Michelle', 'Block 4 Lot 14, Rosal Street', 'BG03', 5, 18000, '2026-08-26', NULL, '2024-07-13'),
('HH-00195', 'Aguilar', 'Noel', 'Block 8 Lot 6, Kalayaan Avenue', 'BG04', 5, 9500, '2026-10-10', NULL, '2024-08-25'),
('HH-00196', 'Mercado', 'Ana Marie', '23 Molave Road', 'BG02', 4, 12000, '2026-10-23', NULL, '2024-08-02'),
('HH-00197', 'Aquino', 'Joel', 'Purok 2, Rosal Street', 'BG01', 4, 10500, '2026-10-16', NULL, '2024-06-30'),
('HH-00198', 'Velasco', 'Angelica', 'Block 7 Lot 5, Kalayaan Avenue', 'BG04', 8, 15500, '2026-09-17', NULL, '2024-07-19'),
('HH-00199', 'Ramos', 'Angelica', 'Block 10 Lot 21, Acacia Street', 'BG03', 5, 12000, '2026-10-16', NULL, '2024-10-20'),
('HH-00200', 'Mercado', 'Evelyn', 'Block 7 Lot 3, Acacia Street', 'BG05', 4, 12000, '2026-09-13', NULL, '2024-05-31');

INSERT INTO households (hh_no, rep_last, rep_frst, address, brgycode, hhsize, income, incdate, phone, regdate) VALUES
('HH-00201', 'Castillo', 'Grace', '77 Molave Road', 'BG01', 5, NULL, NULL, NULL, '2024-10-26'),
('HH-00202', 'Francisco', 'Jennifer', '191 Rosal Street', 'BG04', 4, 15000, '2026-10-01', NULL, '2024-06-19'),
('HH-00203', 'Garcia', 'Liza', 'Block 12 Lot 27, Sampaguita Lane', 'BG01', 5, 15000, '2026-09-07', NULL, '2024-06-24'),
('HH-00204', 'Santos', 'Ernesto', '28 Molave Road', 'BG01', 5, 22000, '2026-09-11', NULL, '2024-07-06'),
('HH-00205', 'Tolentino', 'Maria Teresa', '15 Mabini Street', 'BG02', 3, 0, '2026-08-17', NULL, '2024-08-18'),
('HH-00206', 'Ocampo', 'Marvin', 'Purok 5, Sampaguita Lane', 'BG01', 6, 13500, '2026-08-15', NULL, '2024-06-30'),
('HH-00207', 'Tuazon', 'Liza', 'Block 3 Lot 18, Santol Street', 'BG08', 3, 13500, '2026-10-02', NULL, '2024-08-24'),
('HH-00208', 'Mercado', 'Marites', 'Block 8 Lot 4, Sampaguita Lane', 'BG07', 3, 3500, '2026-10-20', NULL, '2024-06-20'),
('HH-00209', 'Garcia', 'Maricel', 'Block 7 Lot 26, Ilang-Ilang Lane', 'BG04', 3, 9250, '2026-09-16', NULL, '2024-06-02'),
('HH-00210', 'Lorenzo', 'Alfredo', 'Purok 3, Santol Street', 'BG02', 4, 18000, '2026-08-16', NULL, '2024-06-13'),
('HH-00211', 'Fajardo', 'Vilma', 'Purok 3, Mabini Street', 'BG02', 3, 3500, '2026-10-20', NULL, '2024-08-01'),
('HH-00212', 'Mendoza', 'Elena', '111 Kalayaan Avenue', 'BG03', 1, 15000, '2026-09-24', NULL, '2024-10-07'),
('HH-00213', 'Pineda', 'Diana', 'Purok 2, Santol Street', 'BG04', 7, 8050, '2026-10-21', NULL, '2024-10-10'),
('HH-00214', 'Reyes', 'Rosario', 'Purok 5, Acacia Street', 'BG05', 7, 4800, '2026-08-31', NULL, '2024-08-26'),
('HH-00215', 'Tan', 'Jocelyn', 'Block 2 Lot 1, Molave Road', 'BG01', 5, 26750, '2026-09-18', NULL, '2024-08-22'),
('HH-00216', 'Rosales', 'Gabriel', 'Block 16 Lot 21, Rosal Street', 'BG05', 5, 7800, '2026-10-08', NULL, '2024-09-04'),
('HH-00217', 'Estrada', 'Diana', '45 Acacia Street', 'BG01', 3, 0, '2026-08-13', NULL, '2024-10-19'),
('HH-00218', 'Valdez', 'Rosario', 'Purok 6, Acacia Street', 'BG01', 4, 7800, '2026-11-02', NULL, '2024-07-15'),
('HH-00219', 'Dela Cruz', 'Antonio', 'Block 16 Lot 24, Sampaguita Lane', 'BG02', 5, 0, '2026-09-15', NULL, '2024-07-17'),
('HH-00220', 'Castillo', 'Joel', 'Block 10 Lot 16, Mabini Street', 'BG03', 1, 4000, '2026-10-06', NULL, '2024-07-28'),
('HH-00221', 'Tolentino', 'Maricel', '210 Sampaguita Lane', 'BG02', 5, 15500, '2026-10-28', NULL, '2024-10-21'),
('HH-00222', 'Navarro', 'Arnel', 'Purok 6, Mabini Street', 'BG02', 5, 3500, '2026-10-21', NULL, '2024-07-22'),
('HH-00223', 'Marquez', 'Carmela', 'Block 9 Lot 6, Sampaguita Lane', 'BG04', 4, NULL, NULL, NULL, '2024-10-12'),
('HH-00224', 'Pineda', 'Janice', 'Block 13 Lot 11, Talisay Road', 'BG03', 4, 15500, '2026-10-29', NULL, '2024-10-12'),
('HH-00225', 'Flores', 'Elena', 'Block 6 Lot 27, Sampaguita Lane', 'BG03', 3, 18000, '2026-10-03', NULL, '2024-09-09'),
('HH-00226', 'Fajardo', 'Liza', 'Purok 4, Narra Street', 'BG01', 3, 18250, '2026-08-21', NULL, '2024-08-21'),
('HH-00227', 'De Leon', 'Ana Marie', '138 Talisay Road', 'BG05', 2, NULL, NULL, NULL, '2024-08-09'),
('HH-00228', 'Tolentino', 'Noel', 'Block 7 Lot 11, Acacia Street', 'BG02', 4, 6500, '2026-08-07', NULL, '2024-09-27'),
('HH-00229', 'Ignacio', 'Rosario', '124 Ilang-Ilang Lane', 'BG03', 7, 0, '2026-10-31', NULL, '2024-07-01'),
('HH-00230', 'Aquino', 'Catherine', '101 Mabini Street', 'BG07', 5, NULL, NULL, NULL, '2024-09-01'),
('HH-00231', 'Marquez', 'Sheryl', 'Block 9 Lot 13, Ilang-Ilang Lane', 'BG05', 7, NULL, NULL, NULL, '2024-08-14'),
('HH-00232', 'Mercado', 'Rafael', 'Purok 7, Talisay Road', 'BG01', 5, 18000, '2026-08-15', NULL, '2024-09-12'),
('HH-00233', 'Alcantara', 'Rafael', 'Purok 2, Narra Street', 'BG06', 3, 10750, '2026-09-08', NULL, '2024-06-17'),
('HH-00234', 'Lim', 'Catherine', 'Block 15 Lot 18, Kalayaan Avenue', 'BG02', 3, NULL, NULL, NULL, '2024-07-14'),
('HH-00235', 'Flores', 'Ma. Cristina', 'Purok 3, Santol Street', 'BG02', 7, 13500, '2026-09-10', NULL, '2024-06-30'),
('HH-00236', 'Valdez', 'Janice', 'Block 6 Lot 13, Molave Road', 'BG05', 3, NULL, NULL, NULL, '2024-07-16'),
('HH-00237', 'Ignacio', 'Liza', 'Block 15 Lot 24, Acacia Street', 'BG02', 3, 12000, '2026-08-18', NULL, '2024-10-11'),
('HH-00238', 'Bernardo', 'Janice', 'Purok 7, Narra Street', 'BG08', 4, 10500, '2026-10-25', NULL, '2024-08-24'),
('HH-00239', 'Pineda', 'Emmanuel', 'Purok 7, Molave Road', 'BG03', 6, 18250, '2026-10-26', NULL, '2024-08-25'),
('HH-00240', 'Pascual', 'Alfredo', 'Purok 5, Mabini Street', 'BG04', 4, 5300, '2026-08-26', NULL, '2024-08-01'),
('HH-00241', 'Francisco', 'Carmela', 'Block 1 Lot 20, Mabini Street', 'BG01', 5, 0, '2026-10-09', NULL, '2024-08-11'),
('HH-00242', 'Lim', 'Sheryl', '240 Narra Street', 'BG01', 4, 5050, '2026-09-09', NULL, '2024-09-01'),
('HH-00243', 'Castillo', 'Antonio', '167 Molave Road', 'BG06', 6, NULL, NULL, NULL, '2024-08-17'),
('HH-00244', 'Mendoza', 'Emmanuel', 'Block 16 Lot 5, Santol Street', 'BG02', 1, 26500, '2026-08-19', NULL, '2024-07-05'),
('HH-00245', 'Pascual', 'Sheryl', '108 Ilang-Ilang Lane', 'BG04', 1, 18000, '2026-10-11', NULL, '2024-10-01'),
('HH-00246', 'Serrano', 'Elena', '265 Talisay Road', 'BG02', 7, NULL, NULL, NULL, '2024-06-14'),
('HH-00247', 'Abad', 'Patricia', 'Purok 3, Mabini Street', 'BG01', 2, 26500, '2026-09-11', NULL, '2024-07-27'),
('HH-00248', 'Marquez', 'Nathaniel', 'Block 14 Lot 4, Talisay Road', 'BG07', 4, 18000, '2026-10-14', NULL, '2024-09-30'),
('HH-00249', 'Manalo', 'Carlo', '151 Kalayaan Avenue', 'BG01', 4, 3500, '2026-10-30', NULL, '2024-07-09'),
('HH-00250', 'Pineda', 'Arnel', 'Purok 2, Molave Road', 'BG06', 6, 15250, '2026-10-05', NULL, '2024-09-17'),
('HH-00251', 'Salazar', 'Noel', 'Block 16 Lot 23, Sampaguita Lane', 'BG08', 3, 15000, '2026-10-12', NULL, '2024-08-21'),
('HH-00252', 'Domingo', 'Victor', '245 Sampaguita Lane', 'BG04', 7, 0, '2026-09-02', NULL, '2024-09-04'),
('HH-00253', 'Domingo', 'Noel', '14 Rosal Street', 'BG01', 3, 22250, '2026-10-02', NULL, '2024-07-02'),
('HH-00254', 'De Leon', 'Sheryl', '29 Rosal Street', 'BG04', 6, 4800, '2026-10-20', NULL, '2024-10-12'),
('HH-00255', 'Ramos', 'Manuel', 'Block 10 Lot 12, Narra Street', 'BG02', 7, 9000, '2026-10-26', NULL, '2024-08-07'),
('HH-00256', 'Dela Cruz', 'Ruth', 'Purok 7, Sampaguita Lane', 'BG08', 5, 15250, '2026-10-15', NULL, '2024-10-26'),
('HH-00257', 'Cabrera', 'Lourdes', 'Block 6 Lot 10, Rosal Street', 'BG06', 4, 8300, '2026-09-06', NULL, '2024-07-10'),
('HH-00258', 'Rosales', 'Carlo', '22 Molave Road', 'BG03', 4, 22000, '2026-10-03', NULL, '2024-09-14'),
('HH-00259', 'Ramos', 'Rowena', '25 Ilang-Ilang Lane', 'BG03', 5, 12000, '2026-09-03', NULL, '2024-10-11'),
('HH-00260', 'Fajardo', 'Diana', 'Block 15 Lot 1, Kalayaan Avenue', 'BG04', 6, 10500, '2026-09-15', NULL, '2024-08-21');

INSERT INTO applications (app_no, hh_no, appdate, aidtype, statcode, decdate, hhsize, income, incdate, brgycode) VALUES
('HA-2024-00001', 'HH-00135', '2024-11-02', 'HomeRepair', 'APR', '2024-11-15', 3, 2500, '2024-10-08', 'BG03'),
('HA-2024-00002', 'HH-00133', '2024-11-07', 'HousingPlacement', 'APR', '2024-11-27', 3, 4550, '2024-11-03', 'BG01'),
('HA-2024-00003', 'HH-00229', '2024-11-08', 'HousingPlacement', 'APR', '2024-11-24', 7, 0, '2024-10-07', 'BG03'),
('HA-2024-00004', 'HH-00034', '2024-11-09', 'HousingPlacement', 'APR', '2024-11-18', 5, 4800, '2024-10-18', 'BG07'),
('HA-2024-00005', 'HH-00179', '2024-11-10', 'HousingPlacement', 'APR', '2024-12-07', 3, 4750, '2024-10-28', 'BG06'),
('HA-2024-00006', 'HH-00159', '2024-11-10', 'HousingPlacement', 'APR', '2024-11-17', 6, 11500, '2024-10-12', 'BG02'),
('HA-2024-00007', 'HH-00119', '2024-11-11', 'HousingPlacement', 'APR', '2024-11-19', 3, 10500, '2024-10-31', 'BG02'),
('HA-2024-00008', 'HH-00102', '2024-11-11', 'HomeRepair', 'WDR', NULL, 4, 23500, '2024-10-16', 'BG03'),
('HA-2024-00009', 'HH-00035', '2024-11-11', 'HousingPlacement', 'APR', '2025-01-14', 3, 9500, '2024-11-01', 'BG08'),
('HA-2024-00010', 'HH-00218', '2024-11-13', 'HousingPlacement', 'APR', '2024-12-08', 5, 6300, '2024-10-22', 'BG01'),
('HA-2024-00011', 'HH-00219', '2024-11-13', 'HousingPlacement', 'WDR', NULL, 6, 0, '2024-10-20', 'BG02'),
('HA-2024-00012', 'HH-00215', '2024-11-13', 'HousingPlacement', 'URV', NULL, 5, 26250, '2024-10-11', 'BG01'),
('HA-2024-00013', 'HH-00226', '2024-11-14', 'HomeRepair', 'APR', '2024-11-22', 2, 16750, '2024-10-05', 'BG01'),
('HA-2024-00014', 'HH-00030', '2024-11-15', 'HomeRepair', 'REJ', '2024-12-06', 5, 6750, '2024-10-05', 'BG05'),
('HA-2024-00015', 'HH-00234', '2024-11-19', 'HousingPlacement', 'APR', '2024-11-30', 2, NULL, NULL, 'BG02'),
('HA-2024-00016', 'HH-00216', '2024-11-20', 'HomeRepair', 'APR', '2024-12-05', 5, 6300, '2024-11-04', 'BG05'),
('HA-2024-00017', 'HH-00174', '2024-11-22', 'HousingPlacement', 'APR', '2024-12-15', 5, 20500, '2024-11-20', 'BG02'),
('HA-2024-00018', 'HH-00173', '2024-11-23', 'HousingPlacement', 'APR', '2024-12-24', 7, 9000, '2024-10-27', 'BG04'),
('HA-2024-00019', 'HH-00167', '2024-11-24', 'HousingPlacement', 'APR', '2024-12-11', 4, 11500, '2024-10-12', 'BG08'),
('HA-2024-00020', 'HH-00213', '2024-11-24', 'HomeRepair', 'APR', '2024-12-28', 7, 8050, '2024-10-24', 'BG04'),
('HA-2024-00021', 'HH-00202', '2024-11-24', 'HomeRepair', 'URV', NULL, 4, 13500, '2024-10-21', 'BG04'),
('HA-2024-00022', 'HH-00215', '2024-11-25', 'HomeRepair', 'APR', '2024-12-15', 5, 26750, '2024-11-05', 'BG01'),
('HA-2024-00023', 'HH-00191', '2024-11-26', 'HousingPlacement', 'APR', '2024-12-23', 6, 12000, '2024-11-11', 'BG04'),
('HA-2024-00024', 'HH-00118', '2024-11-27', 'HomeRepair', 'APR', '2024-12-22', 2, 3550, '2024-11-18', 'BG01'),
('HA-2024-00025', 'HH-00076', '2024-11-28', 'HousingPlacement', 'APR', '2024-12-20', 3, NULL, NULL, 'BG03'),
('HA-2024-00026', 'HH-00062', '2024-11-29', 'HousingPlacement', 'APR', '2024-12-11', 7, 21500, '2024-10-23', 'BG01'),
('HA-2024-00027', 'HH-00129', '2024-11-30', 'HousingPlacement', 'APR', '2025-01-18', 5, NULL, NULL, 'BG01'),
('HA-2024-00028', 'HH-00027', '2024-12-01', 'HomeRepair', 'URV', NULL, 7, 13500, '2024-11-08', 'BG06'),
('HA-2024-00029', 'HH-00068', '2024-12-01', 'HomeRepair', 'URV', NULL, 3, 27500, '2024-11-23', 'BG04'),
('HA-2024-00030', 'HH-00091', '2024-12-02', 'HousingPlacement', 'APR', '2024-12-30', 3, 0, '2024-11-09', 'BG06'),
('HA-2024-00031', 'HH-00160', '2024-12-04', 'HousingPlacement', 'SUB', NULL, 3, 19000, '2024-10-25', 'BG03'),
('HA-2024-00032', 'HH-00195', '2024-12-07', 'HousingPlacement', 'APR', '2025-01-20', 6, 9500, '2024-11-20', 'BG05'),
('HA-2024-00033', 'HH-00025', '2024-12-08', 'HousingPlacement', 'APR', '2025-01-11', 5, 7000, '2024-12-01', 'BG02'),
('HA-2024-00034', 'HH-00205', '2024-12-09', 'HousingPlacement', 'APR', '2024-12-31', 3, 0, '2024-11-10', 'BG02'),
('HA-2024-00035', 'HH-00064', '2024-12-11', 'HomeRepair', 'REJ', '2024-12-31', 1, 18000, '2024-11-21', 'BG02'),
('HA-2024-00036', 'HH-00092', '2024-12-11', 'HomeRepair', 'APR', '2025-01-04', 4, 3300, '2024-10-29', 'BG04'),
('HA-2024-00037', 'HH-00201', '2024-12-12', 'HomeRepair', 'APR', '2025-01-13', 5, NULL, NULL, 'BG01'),
('HA-2024-00038', 'HH-00086', '2024-12-16', 'HousingPlacement', 'APR', '2024-12-29', 4, 12000, '2024-11-06', 'BG04'),
('HA-2024-00039', 'HH-00159', '2024-12-16', 'HousingPlacement', 'APR', '2024-12-23', 6, 10500, '2024-12-14', 'BG02'),
('HA-2024-00040', 'HH-00090', '2024-12-19', 'HousingPlacement', 'SUB', NULL, 2, 12000, '2024-12-17', 'BG01'),
('HA-2024-00041', 'HH-00141', '2024-12-20', 'HousingPlacement', 'APR', '2025-01-01', 4, 22000, '2024-11-15', 'BG04'),
('HA-2024-00042', 'HH-00156', '2024-12-20', 'HousingPlacement', 'WDR', NULL, 2, 15500, '2024-11-23', 'BG01'),
('HA-2024-00043', 'HH-00128', '2024-12-21', 'HomeRepair', 'APR', '2025-01-29', 4, 10750, '2024-12-08', 'BG02'),
('HA-2024-00044', 'HH-00034', '2024-12-22', 'HousingPlacement', 'WDR', NULL, 4, 5300, '2024-11-14', 'BG05'),
('HA-2024-00045', 'HH-00159', '2024-12-23', 'HomeRepair', 'REJ', '2025-02-24', 5, 11500, '2024-11-22', 'BG02'),
('HA-2024-00046', 'HH-00067', '2024-12-24', 'HousingPlacement', 'APR', '2025-01-28', 5, 11750, '2024-12-21', 'BG01'),
('HA-2024-00047', 'HH-00011', '2024-12-24', 'HousingPlacement', 'APR', '2025-01-19', 3, 17500, '2024-11-26', 'BG03'),
('HA-2024-00048', 'HH-00148', '2024-12-26', 'HomeRepair', 'WDR', NULL, 4, 6050, '2024-11-12', 'BG02'),
('HA-2024-00049', 'HH-00002', '2024-12-27', 'HousingPlacement', 'APR', '2025-01-19', 5, 12000, '2024-12-10', 'BG01'),
('HA-2024-00050', 'HH-00186', '2024-12-28', 'HomeRepair', 'URV', NULL, 4, 14500, '2024-12-09', 'BG01'),
('HA-2024-00051', 'HH-00066', '2024-12-30', 'HomeRepair', 'URV', NULL, 6, 15250, '2024-12-23', 'BG01'),
('HA-2024-00052', 'HH-00227', '2024-12-30', 'HousingPlacement', 'APR', '2025-01-24', 1, NULL, NULL, 'BG05'),
('HA-2025-00053', 'HH-00181', '2025-01-02', 'HousingPlacement', 'APR', '2025-01-19', 4, 0, '2024-12-01', 'BG04'),
('HA-2025-00054', 'HH-00034', '2025-01-03', 'HomeRepair', 'APR', '2025-02-04', 5, 4800, '2024-12-04', 'BG05'),
('HA-2025-00055', 'HH-00086', '2025-01-04', 'HomeRepair', 'WDR', NULL, 4, 13000, '2024-12-18', 'BG04'),
('HA-2025-00056', 'HH-00054', '2025-01-04', 'HousingPlacement', 'WDR', NULL, 2, 10500, '2024-12-10', 'BG04'),
('HA-2025-00057', 'HH-00121', '2025-01-05', 'HomeRepair', 'APR', '2025-01-23', 1, 0, '2024-12-14', 'BG02'),
('HA-2025-00058', 'HH-00156', '2025-01-05', 'HousingPlacement', 'APR', '2025-02-21', 4, 15500, '2024-12-11', 'BG01'),
('HA-2025-00059', 'HH-00023', '2025-01-05', 'HousingPlacement', 'APR', '2025-01-17', 3, 0, '2024-11-29', 'BG08'),
('HA-2025-00060', 'HH-00196', '2025-01-06', 'HomeRepair', 'APR', '2025-01-25', 3, 13000, '2024-11-24', 'BG02'),
('HA-2025-00061', 'HH-00013', '2025-01-07', 'HomeRepair', 'APR', '2025-02-04', 6, 12000, '2024-11-27', 'BG02'),
('HA-2025-00062', 'HH-00092', '2025-01-12', 'HousingPlacement', 'URV', NULL, 4, 3300, '2025-01-08', 'BG04'),
('HA-2025-00063', 'HH-00216', '2025-01-13', 'HousingPlacement', 'SUB', NULL, 5, 7800, '2024-12-06', 'BG05'),
('HA-2025-00064', 'HH-00186', '2025-01-14', 'HousingPlacement', 'APR', '2025-02-07', 4, 15000, '2024-12-12', 'BG01'),
('HA-2025-00065', 'HH-00015', '2025-01-15', 'HousingPlacement', 'APR', '2025-01-30', 3, 10500, '2024-12-08', 'BG08'),
('HA-2025-00066', 'HH-00196', '2025-01-16', 'HousingPlacement', 'APR', '2025-01-31', 4, 10500, '2025-01-08', 'BG02'),
('HA-2025-00067', 'HH-00178', '2025-01-16', 'HousingPlacement', 'APR', '2025-01-27', 4, 14500, '2024-12-11', 'BG02'),
('HA-2025-00068', 'HH-00094', '2025-01-18', 'HomeRepair', 'APR', '2025-02-03', 1, NULL, NULL, 'BG08'),
('HA-2025-00069', 'HH-00088', '2025-01-18', 'HousingPlacement', 'APR', '2025-02-04', 8, 13500, '2024-12-10', 'BG01'),
('HA-2025-00070', 'HH-00004', '2025-01-20', 'HousingPlacement', 'APR', '2025-02-01', 5, 4250, '2025-01-05', 'BG07'),
('HA-2025-00071', 'HH-00115', '2025-01-21', 'HousingPlacement', 'APR', '2025-02-06', 4, 7000, '2025-01-17', 'BG05'),
('HA-2025-00072', 'HH-00161', '2025-01-27', 'HomeRepair', 'APR', '2025-03-01', 2, 15000, '2024-12-22', 'BG05'),
('HA-2025-00073', 'HH-00028', '2025-01-30', 'HousingPlacement', 'WDR', NULL, 3, 13500, '2024-12-17', 'BG01'),
('HA-2025-00074', 'HH-00200', '2025-01-31', 'HousingPlacement', 'APR', '2025-02-08', 3, 12000, '2025-01-23', 'BG05'),
('HA-2025-00075', 'HH-00167', '2025-01-31', 'HomeRepair', 'URV', NULL, 2, 10000, '2024-12-20', 'BG08'),
('HA-2025-00076', 'HH-00214', '2025-02-05', 'HousingPlacement', 'APR', '2025-02-24', 6, 4800, '2024-12-30', 'BG05'),
('HA-2025-00077', 'HH-00167', '2025-02-09', 'HousingPlacement', 'APR', '2025-03-26', 3, 10000, '2025-01-16', 'BG08'),
('HA-2025-00078', 'HH-00106', '2025-02-09', 'HousingPlacement', 'APR', '2025-03-24', 4, 13500, '2025-01-08', 'BG01'),
('HA-2025-00079', 'HH-00141', '2025-02-09', 'HomeRepair', 'APR', '2025-02-27', 6, 20500, '2024-12-30', 'BG04'),
('HA-2025-00080', 'HH-00158', '2025-02-09', 'HomeRepair', 'APR', '2025-02-28', 1, 0, '2025-01-03', 'BG02'),
('HA-2025-00081', 'HH-00086', '2025-02-10', 'HousingPlacement', 'URV', NULL, 4, 12500, '2025-01-02', 'BG04'),
('HA-2025-00082', 'HH-00183', '2025-02-11', 'HousingPlacement', 'APR', '2025-04-11', 6, 11500, '2025-01-23', 'BG08'),
('HA-2025-00083', 'HH-00002', '2025-02-12', 'HousingPlacement', 'WDR', NULL, 4, 12500, '2025-01-17', 'BG01'),
('HA-2025-00084', 'HH-00008', '2025-02-12', 'HomeRepair', 'APR', '2025-03-29', 1, 6500, '2025-01-23', 'BG02'),
('HA-2025-00085', 'HH-00029', '2025-02-12', 'HousingPlacement', 'APR', '2025-03-20', 5, 26500, '2025-02-08', 'BG01'),
('HA-2025-00086', 'HH-00218', '2025-02-12', 'HousingPlacement', 'APR', '2025-03-02', 4, 6300, '2025-01-11', 'BG01'),
('HA-2025-00087', 'HH-00232', '2025-02-14', 'HousingPlacement', 'APR', '2025-03-13', 4, 17500, '2025-02-04', 'BG01'),
('HA-2025-00088', 'HH-00019', '2025-02-16', 'HousingPlacement', 'APR', '2025-03-15', 3, NULL, NULL, 'BG02'),
('HA-2025-00089', 'HH-00181', '2025-02-18', 'HomeRepair', 'URV', NULL, 4, 0, '2025-02-06', 'BG04'),
('HA-2025-00090', 'HH-00203', '2025-02-18', 'HomeRepair', 'APR', '2025-03-24', 5, 16000, '2025-02-16', 'BG01'),
('HA-2025-00091', 'HH-00056', '2025-02-21', 'HousingPlacement', 'APR', '2025-03-13', 2, 18500, '2025-02-16', 'BG02'),
('HA-2025-00092', 'HH-00038', '2025-02-21', 'HousingPlacement', 'APR', '2025-03-06', 6, 7500, '2025-02-21', 'BG04'),
('HA-2025-00093', 'HH-00054', '2025-02-22', 'HousingPlacement', 'APR', '2025-04-20', 4, 10500, '2025-02-08', 'BG04'),
('HA-2025-00094', 'HH-00062', '2025-02-22', 'HousingPlacement', 'APR', '2025-03-09', 6, 23000, '2025-02-09', 'BG01'),
('HA-2025-00095', 'HH-00212', '2025-02-23', 'HomeRepair', 'APR', '2025-03-07', 1, 16000, '2025-01-29', 'BG03'),
('HA-2025-00096', 'HH-00073', '2025-02-24', 'HomeRepair', 'REJ', '2025-03-31', 3, 21000, '2025-02-22', 'BG06'),
('HA-2025-00097', 'HH-00218', '2025-02-24', 'HomeRepair', 'APR', '2025-03-28', 3, 7800, '2025-02-02', 'BG01'),
('HA-2025-00098', 'HH-00017', '2025-02-26', 'HousingPlacement', 'APR', '2025-03-22', 1, 16500, '2025-02-09', 'BG02'),
('HA-2025-00099', 'HH-00120', '2025-02-26', 'HomeRepair', 'SUB', NULL, 4, 9500, '2025-02-25', 'BG02'),
('HA-2025-00100', 'HH-00006', '2025-02-28', 'HousingPlacement', 'REJ', '2025-03-31', 4, NULL, NULL, 'BG06');

INSERT INTO applications (app_no, hh_no, appdate, aidtype, statcode, decdate, hhsize, income, incdate, brgycode) VALUES
('HA-2025-00101', 'HH-00077', '2025-03-01', 'HousingPlacement', 'REJ', '2025-04-15', 6, 26500, '2025-01-19', 'BG01'),
('HA-2025-00102', 'HH-00163', '2025-03-03', 'HousingPlacement', 'APR', '2025-03-10', 4, 0, '2025-02-07', 'BG05'),
('HA-2025-00103', 'HH-00105', '2025-03-06', 'HomeRepair', 'APR', '2025-03-31', 2, 5050, '2025-01-25', 'BG04'),
('HA-2025-00104', 'HH-00231', '2025-03-06', 'HomeRepair', 'APR', '2025-03-29', 6, NULL, NULL, 'BG05'),
('HA-2025-00105', 'HH-00065', '2025-03-07', 'HousingPlacement', 'WDR', NULL, 4, 0, '2025-02-23', 'BG07'),
('HA-2025-00106', 'HH-00050', '2025-03-07', 'HousingPlacement', 'APR', '2025-03-20', 2, 15000, '2025-01-27', 'BG03'),
('HA-2025-00107', 'HH-00190', '2025-03-10', 'HomeRepair', 'APR', '2025-04-14', 1, 3500, '2025-02-11', 'BG06'),
('HA-2025-00108', 'HH-00124', '2025-03-12', 'HomeRepair', 'APR', '2025-04-28', 4, 10500, '2025-03-07', 'BG02'),
('HA-2025-00109', 'HH-00038', '2025-03-17', 'HomeRepair', 'URV', NULL, 5, 7500, '2025-03-12', 'BG04'),
('HA-2025-00110', 'HH-00008', '2025-03-19', 'HomeRepair', 'APR', '2025-04-23', 1, 6500, '2025-02-09', 'BG02'),
('HA-2025-00111', 'HH-00120', '2025-03-19', 'HomeRepair', 'APR', '2025-04-10', 3, 10000, '2025-02-22', 'BG02'),
('HA-2025-00112', 'HH-00087', '2025-03-19', 'HomeRepair', 'APR', '2025-04-10', 5, 11000, '2025-03-01', 'BG01'),
('HA-2025-00113', 'HH-00008', '2025-03-19', 'HomeRepair', 'APR', '2025-04-06', 1, 7000, '2025-03-11', 'BG02'),
('HA-2025-00114', 'HH-00119', '2025-03-21', 'HousingPlacement', 'REJ', '2025-04-09', 4, 12000, '2025-02-23', 'BG02'),
('HA-2025-00115', 'HH-00097', '2025-03-21', 'HousingPlacement', 'APR', '2025-04-06', 3, 12000, '2025-02-04', 'BG03'),
('HA-2025-00116', 'HH-00157', '2025-03-25', 'HomeRepair', 'APR', '2025-04-05', 3, 9500, '2025-03-23', 'BG01'),
('HA-2025-00117', 'HH-00109', '2025-03-25', 'HousingPlacement', 'REJ', '2025-04-05', 6, 4800, '2025-03-09', 'BG04'),
('HA-2025-00118', 'HH-00136', '2025-03-26', 'HousingPlacement', 'APR', '2025-04-21', 3, 13500, '2025-02-19', 'BG03'),
('HA-2025-00119', 'HH-00012', '2025-03-27', 'HomeRepair', 'APR', '2025-04-07', 1, 19000, '2025-02-12', 'BG01'),
('HA-2025-00120', 'HH-00045', '2025-03-28', 'HousingPlacement', 'APR', '2025-04-06', 2, 18000, '2025-03-21', 'BG05'),
('HA-2025-00121', 'HH-00092', '2025-03-29', 'HousingPlacement', 'APR', '2025-04-23', 3, 5800, '2025-02-28', 'BG04'),
('HA-2025-00122', 'HH-00086', '2025-04-02', 'HomeRepair', 'REJ', '2025-04-18', 5, 12500, '2025-03-02', 'BG04'),
('HA-2025-00123', 'HH-00089', '2025-04-03', 'HousingPlacement', 'REJ', '2025-04-21', 4, 3000, '2025-04-01', 'BG02'),
('HA-2025-00124', 'HH-00128', '2025-04-04', 'HomeRepair', 'REJ', '2025-04-14', 4, 9250, '2025-03-13', 'BG02'),
('HA-2025-00125', 'HH-00050', '2025-04-04', 'HousingPlacement', 'APR', '2025-04-13', 1, 14500, '2025-03-17', 'BG03'),
('HA-2025-00126', 'HH-00125', '2025-04-06', 'HousingPlacement', 'APR', '2025-05-01', 3, 2500, '2025-04-03', 'BG07'),
('HA-2025-00127', 'HH-00144', '2025-04-06', 'HomeRepair', 'APR', '2025-06-03', 6, 7800, '2025-03-15', 'BG03'),
('HA-2025-00128', 'HH-00010', '2025-04-07', 'HousingPlacement', 'APR', '2025-04-23', 8, 0, '2025-03-25', 'BG01'),
('HA-2025-00129', 'HH-00105', '2025-04-07', 'HousingPlacement', 'APR', '2025-05-11', 1, 5050, '2025-03-28', 'BG04'),
('HA-2025-00130', 'HH-00125', '2025-04-09', 'HomeRepair', 'APR', '2025-04-18', 4, 2500, '2025-03-31', 'BG04'),
('HA-2025-00131', 'HH-00030', '2025-04-09', 'HomeRepair', 'APR', '2025-04-22', 5, 6250, '2025-04-02', 'BG05'),
('HA-2025-00132', 'HH-00231', '2025-04-10', 'HousingPlacement', 'APR', '2025-04-28', 6, NULL, NULL, 'BG05'),
('HA-2025-00133', 'HH-00068', '2025-04-13', 'HomeRepair', 'REJ', '2025-05-15', 3, 26500, '2025-03-27', 'BG04'),
('HA-2025-00134', 'HH-00017', '2025-04-14', 'HomeRepair', 'URV', NULL, 1, 18000, '2025-03-25', 'BG02'),
('HA-2025-00135', 'HH-00058', '2025-04-15', 'HomeRepair', 'APR', '2025-05-20', 6, 7800, '2025-03-21', 'BG03'),
('HA-2025-00136', 'HH-00090', '2025-04-16', 'HousingPlacement', 'APR', '2025-04-28', 3, 14000, '2025-03-29', 'BG01'),
('HA-2025-00137', 'HH-00076', '2025-04-17', 'HomeRepair', 'WDR', NULL, 4, NULL, NULL, 'BG03'),
('HA-2025-00138', 'HH-00109', '2025-04-18', 'HousingPlacement', 'REJ', '2025-05-01', 6, 4800, '2025-03-11', 'BG04'),
('HA-2025-00139', 'HH-00017', '2025-04-19', 'HousingPlacement', 'APR', '2025-05-21', 2, 18500, '2025-03-12', 'BG02'),
('HA-2025-00140', 'HH-00021', '2025-04-21', 'HousingPlacement', 'APR', '2025-06-08', 7, 16500, '2025-04-16', 'BG02'),
('HA-2025-00141', 'HH-00101', '2025-04-24', 'HomeRepair', 'APR', '2025-05-25', 4, 18500, '2025-03-13', 'BG04'),
('HA-2025-00142', 'HH-00109', '2025-04-26', 'HomeRepair', 'APR', '2025-05-15', 6, 5800, '2025-03-27', 'BG04'),
('HA-2025-00143', 'HH-00100', '2025-04-29', 'HousingPlacement', 'APR', '2025-06-26', 4, 10500, '2025-04-14', 'BG01'),
('HA-2025-00144', 'HH-00143', '2025-04-29', 'HomeRepair', 'APR', '2025-05-25', 2, 6500, '2025-04-17', 'BG03'),
('HA-2025-00145', 'HH-00034', '2025-04-29', 'HomeRepair', 'APR', '2025-07-02', 5, 5800, '2025-04-20', 'BG05'),
('HA-2025-00146', 'HH-00021', '2025-04-30', 'HousingPlacement', 'APR', '2025-05-19', 6, 19000, '2025-04-16', 'BG02'),
('HA-2025-00147', 'HH-00158', '2025-05-02', 'HousingPlacement', 'APR', '2025-05-15', 1, 0, '2025-03-31', 'BG02'),
('HA-2025-00148', 'HH-00204', '2025-05-03', 'HousingPlacement', 'APR', '2025-05-11', 5, 22500, '2025-03-20', 'BG01'),
('HA-2025-00149', 'HH-00229', '2025-05-04', 'HomeRepair', 'REJ', '2025-05-17', 7, 0, '2025-04-16', 'BG07'),
('HA-2025-00150', 'HH-00147', '2025-05-05', 'HomeRepair', 'APR', '2025-05-19', 2, 25000, '2025-04-19', 'BG01'),
('HA-2025-00151', 'HH-00222', '2025-05-06', 'HousingPlacement', 'APR', '2025-06-24', 5, 4000, '2025-04-08', 'BG02'),
('HA-2025-00152', 'HH-00178', '2025-05-08', 'HomeRepair', 'APR', '2025-07-01', 4, 14500, '2025-03-29', 'BG02'),
('HA-2025-00153', 'HH-00205', '2025-05-08', 'HousingPlacement', 'APR', '2025-05-19', 3, 0, '2025-04-01', 'BG02'),
('HA-2025-00154', 'HH-00160', '2025-05-12', 'HomeRepair', 'APR', '2025-05-26', 3, 16500, '2025-04-17', 'BG03'),
('HA-2025-00155', 'HH-00026', '2025-05-13', 'HomeRepair', 'APR', '2025-07-12', 6, NULL, NULL, 'BG02'),
('HA-2025-00156', 'HH-00130', '2025-05-13', 'HomeRepair', 'WDR', NULL, 2, NULL, NULL, 'BG06'),
('HA-2025-00157', 'HH-00156', '2025-05-14', 'HomeRepair', 'APR', '2025-05-29', 3, 15500, '2025-04-08', 'BG01'),
('HA-2025-00158', 'HH-00079', '2025-05-15', 'HomeRepair', 'WDR', NULL, 3, 5050, '2025-05-11', 'BG01'),
('HA-2025-00159', 'HH-00208', '2025-05-16', 'HomeRepair', 'APR', '2025-06-12', 3, 3000, '2025-04-05', 'BG07'),
('HA-2025-00160', 'HH-00031', '2025-05-17', 'HomeRepair', 'REJ', '2025-06-02', 4, 6500, '2025-04-06', 'BG04'),
('HA-2025-00161', 'HH-00221', '2025-05-18', 'HomeRepair', 'APR', '2025-05-26', 5, 16000, '2025-04-19', 'BG02'),
('HA-2025-00162', 'HH-00222', '2025-05-19', 'HousingPlacement', 'WDR', NULL, 5, 3500, '2025-04-13', 'BG02'),
('HA-2025-00163', 'HH-00064', '2025-05-20', 'HomeRepair', 'APR', '2025-06-16', 2, 18000, '2025-04-16', 'BG02'),
('HA-2025-00164', 'HH-00198', '2025-05-20', 'HomeRepair', 'APR', '2025-06-06', 8, 15500, '2025-05-09', 'BG04'),
('HA-2025-00165', 'HH-00226', '2025-05-22', 'HousingPlacement', 'APR', '2025-06-10', 4, 18750, '2025-05-11', 'BG01'),
('HA-2025-00166', 'HH-00056', '2025-05-23', 'HomeRepair', 'APR', '2025-06-24', 4, 16500, '2025-05-17', 'BG02'),
('HA-2025-00167', 'HH-00156', '2025-05-24', 'HomeRepair', 'REJ', '2025-07-10', 4, 16500, '2025-05-18', 'BG01'),
('HA-2025-00168', 'HH-00035', '2025-05-25', 'HomeRepair', 'APR', '2025-06-05', 3, 11000, '2025-05-08', 'BG08'),
('HA-2025-00169', 'HH-00220', '2025-05-27', 'HomeRepair', 'APR', '2025-06-18', 1, 2500, '2025-05-01', 'BG03'),
('HA-2025-00170', 'HH-00197', '2025-05-27', 'HousingPlacement', 'WDR', NULL, 5, 10500, '2025-04-30', 'BG01'),
('HA-2025-00171', 'HH-00019', '2025-05-29', 'HousingPlacement', 'REJ', '2025-06-24', 3, NULL, NULL, 'BG02'),
('HA-2025-00172', 'HH-00217', '2025-05-29', 'HomeRepair', 'WDR', NULL, 3, 0, '2025-05-21', 'BG01'),
('HA-2025-00173', 'HH-00059', '2025-05-30', 'HomeRepair', 'APR', '2025-06-30', 2, 11000, '2025-04-23', 'BG01'),
('HA-2025-00174', 'HH-00152', '2025-06-01', 'HousingPlacement', 'APR', '2025-06-17', 2, 3250, '2025-05-19', 'BG04'),
('HA-2025-00175', 'HH-00075', '2025-06-01', 'HousingPlacement', 'APR', '2025-06-28', 6, 15250, '2025-05-21', 'BG01'),
('HA-2025-00176', 'HH-00073', '2025-06-01', 'HomeRepair', 'APR', '2025-06-23', 4, 22500, '2025-04-20', 'BG06'),
('HA-2025-00177', 'HH-00162', '2025-06-01', 'HousingPlacement', 'REJ', '2025-06-10', 3, 26250, '2025-05-11', 'BG06'),
('HA-2025-00178', 'HH-00122', '2025-06-03', 'HomeRepair', 'APR', '2025-07-03', 5, 13750, '2025-05-21', 'BG05'),
('HA-2025-00179', 'HH-00045', '2025-06-06', 'HomeRepair', 'APR', '2025-06-15', 1, 18500, '2025-06-04', 'BG03'),
('HA-2025-00180', 'HH-00100', '2025-06-09', 'HomeRepair', 'REJ', '2025-08-06', 3, 10000, '2025-05-17', 'BG01'),
('HA-2025-00181', 'HH-00212', '2025-06-09', 'HomeRepair', 'APR', '2025-07-07', 1, 15000, '2025-06-02', 'BG03'),
('HA-2025-00182', 'HH-00022', '2025-06-10', 'HomeRepair', 'APR', '2025-07-15', 3, 4000, '2025-05-18', 'BG06'),
('HA-2025-00183', 'HH-00200', '2025-06-14', 'HomeRepair', 'APR', '2025-07-01', 3, 13000, '2025-05-06', 'BG05'),
('HA-2025-00184', 'HH-00121', '2025-06-15', 'HousingPlacement', 'APR', '2025-07-21', 1, 0, '2025-05-04', 'BG02'),
('HA-2025-00185', 'HH-00198', '2025-06-15', 'HousingPlacement', 'APR', '2025-07-27', 8, 15500, '2025-06-08', 'BG04'),
('HA-2025-00186', 'HH-00192', '2025-06-17', 'HousingPlacement', 'URV', NULL, 7, 12000, '2025-06-10', 'BG05'),
('HA-2025-00187', 'HH-00187', '2025-06-17', 'HousingPlacement', 'URV', NULL, 4, NULL, NULL, 'BG02'),
('HA-2025-00188', 'HH-00135', '2025-06-17', 'HousingPlacement', 'APR', '2025-07-14', 5, 3500, '2025-06-04', 'BG03'),
('HA-2025-00189', 'HH-00233', '2025-06-18', 'HomeRepair', 'SUB', NULL, 3, 10750, '2025-06-14', 'BG06'),
('HA-2025-00190', 'HH-00097', '2025-06-19', 'HousingPlacement', 'APR', '2025-07-01', 4, 12000, '2025-05-05', 'BG03'),
('HA-2025-00191', 'HH-00110', '2025-06-20', 'HomeRepair', 'WDR', NULL, 7, 5500, '2025-05-17', 'BG02'),
('HA-2025-00192', 'HH-00211', '2025-06-22', 'HousingPlacement', 'APR', '2025-07-01', 3, 3500, '2025-06-02', 'BG02'),
('HA-2025-00193', 'HH-00174', '2025-06-24', 'HousingPlacement', 'WDR', NULL, 4, 22000, '2025-06-02', 'BG02'),
('HA-2025-00194', 'HH-00068', '2025-06-26', 'HomeRepair', 'URV', NULL, 3, 27000, '2025-06-15', 'BG04'),
('HA-2025-00195', 'HH-00015', '2025-06-26', 'HousingPlacement', 'WDR', NULL, 4, 9000, '2025-05-25', 'BG08'),
('HA-2025-00196', 'HH-00109', '2025-06-29', 'HousingPlacement', 'APR', '2025-07-24', 6, 5800, '2025-05-18', 'BG04'),
('HA-2025-00197', 'HH-00225', '2025-07-01', 'HomeRepair', 'APR', '2025-07-13', 2, 18000, '2025-06-18', 'BG03'),
('HA-2025-00198', 'HH-00228', '2025-07-03', 'HomeRepair', 'REJ', '2025-08-07', 4, 6000, '2025-05-22', 'BG02'),
('HA-2025-00199', 'HH-00052', '2025-07-04', 'HousingPlacement', 'SUB', NULL, 2, 26750, '2025-05-27', 'BG04'),
('HA-2025-00200', 'HH-00099', '2025-07-04', 'HomeRepair', 'APR', '2025-07-23', 4, 3500, '2025-06-02', 'BG04');

INSERT INTO applications (app_no, hh_no, appdate, aidtype, statcode, decdate, hhsize, income, incdate, brgycode) VALUES
('HA-2025-00201', 'HH-00040', '2025-07-05', 'HousingPlacement', 'APR', '2025-07-24', 3, 7750, '2025-07-04', 'BG05'),
('HA-2025-00202', 'HH-00013', '2025-07-06', 'HomeRepair', 'WDR', NULL, 6, 13000, '2025-06-27', 'BG02'),
('HA-2025-00203', 'HH-00001', '2025-07-08', 'HomeRepair', 'APR', '2025-08-12', 1, 0, '2025-06-17', 'BG05'),
('HA-2025-00204', 'HH-00093', '2025-07-08', 'HomeRepair', 'APR', '2025-07-23', 5, 6500, '2025-07-03', 'BG02'),
('HA-2025-00205', 'HH-00201', '2025-07-09', 'HousingPlacement', 'URV', NULL, 4, NULL, NULL, 'BG01'),
('HA-2025-00206', 'HH-00056', '2025-07-13', 'HousingPlacement', 'APR', '2025-07-22', 2, 18500, '2025-07-02', 'BG02'),
('HA-2025-00207', 'HH-00041', '2025-07-14', 'HousingPlacement', 'APR', '2025-08-15', 5, NULL, NULL, 'BG06'),
('HA-2025-00208', 'HH-00094', '2025-07-15', 'HomeRepair', 'APR', '2025-07-27', 1, NULL, NULL, 'BG08'),
('HA-2025-00209', 'HH-00170', '2025-07-17', 'HousingPlacement', 'APR', '2025-09-07', 2, 13500, '2025-06-18', 'BG04'),
('HA-2025-00210', 'HH-00193', '2025-07-17', 'HousingPlacement', 'APR', '2025-08-17', 4, 8500, '2025-06-08', 'BG08'),
('HA-2025-00211', 'HH-00080', '2025-07-19', 'HomeRepair', 'APR', '2025-08-14', 5, 0, '2025-07-19', 'BG03'),
('HA-2025-00212', 'HH-00074', '2025-07-19', 'HousingPlacement', 'APR', '2025-09-17', 5, 18500, '2025-06-21', 'BG01'),
('HA-2025-00213', 'HH-00023', '2025-07-19', 'HousingPlacement', 'APR', '2025-08-09', 3, 0, '2025-07-17', 'BG08'),
('HA-2025-00214', 'HH-00224', '2025-07-20', 'HousingPlacement', 'APR', '2025-07-29', 4, 15000, '2025-07-01', 'BG03'),
('HA-2025-00215', 'HH-00006', '2025-07-21', 'HousingPlacement', 'URV', NULL, 3, NULL, NULL, 'BG06'),
('HA-2025-00216', 'HH-00056', '2025-07-21', 'HousingPlacement', 'APR', '2025-08-16', 3, 19000, '2025-06-08', 'BG02'),
('HA-2025-00217', 'HH-00154', '2025-07-21', 'HousingPlacement', 'APR', '2025-09-03', 6, 13500, '2025-07-09', 'BG04'),
('HA-2025-00218', 'HH-00123', '2025-07-23', 'HousingPlacement', 'APR', '2025-08-09', 5, 8050, '2025-06-12', 'BG03'),
('HA-2025-00219', 'HH-00001', '2025-07-25', 'HousingPlacement', 'WDR', NULL, 1, 0, '2025-07-14', 'BG05'),
('HA-2025-00220', 'HH-00033', '2025-07-25', 'HomeRepair', 'APR', '2025-08-17', 7, 13000, '2025-06-23', 'BG05'),
('HA-2025-00221', 'HH-00180', '2025-07-28', 'HousingPlacement', 'APR', '2025-09-05', 4, 0, '2025-06-15', 'BG01'),
('HA-2025-00222', 'HH-00190', '2025-07-28', 'HousingPlacement', 'APR', '2025-08-14', 1, 3500, '2025-06-18', 'BG06'),
('HA-2025-00223', 'HH-00193', '2025-07-29', 'HousingPlacement', 'WDR', NULL, 3, 9000, '2025-06-18', 'BG08'),
('HA-2025-00224', 'HH-00162', '2025-07-29', 'HomeRepair', 'APR', '2025-09-02', 4, 25250, '2025-06-25', 'BG06'),
('HA-2025-00225', 'HH-00079', '2025-07-31', 'HousingPlacement', 'APR', '2025-08-15', 3, 5050, '2025-07-03', 'BG01'),
('HA-2025-00226', 'HH-00053', '2025-07-31', 'HomeRepair', 'APR', '2025-08-17', 4, 8800, '2025-06-19', 'BG03'),
('HA-2025-00227', 'HH-00194', '2025-07-31', 'HousingPlacement', 'APR', '2025-08-13', 5, 18000, '2025-07-05', 'BG03'),
('HA-2025-00228', 'HH-00057', '2025-08-02', 'HomeRepair', 'REJ', '2025-08-24', 1, NULL, NULL, 'BG02'),
('HA-2025-00229', 'HH-00014', '2025-08-02', 'HomeRepair', 'APR', '2025-08-28', 8, NULL, NULL, 'BG07'),
('HA-2025-00230', 'HH-00049', '2025-08-02', 'HomeRepair', 'APR', '2025-08-22', 5, 23000, '2025-06-20', 'BG03'),
('HA-2025-00231', 'HH-00046', '2025-08-06', 'HomeRepair', 'REJ', '2025-09-02', 3, 12250, '2025-07-31', 'BG01'),
('HA-2025-00232', 'HH-00143', '2025-08-06', 'HousingPlacement', 'SUB', NULL, 4, 6500, '2025-08-02', 'BG03'),
('HA-2025-00233', 'HH-00216', '2025-08-10', 'HousingPlacement', 'APR', '2025-08-30', 5, 8300, '2025-07-15', 'BG05'),
('HA-2025-00234', 'HH-00092', '2025-08-10', 'HousingPlacement', 'APR', '2025-09-22', 4, 3300, '2025-07-15', 'BG04'),
('HA-2025-00235', 'HH-00095', '2025-08-10', 'HousingPlacement', 'APR', '2025-10-05', 3, 12250, '2025-06-27', 'BG02'),
('HA-2025-00236', 'HH-00121', '2025-08-12', 'HousingPlacement', 'APR', '2025-10-09', 1, 0, '2025-08-11', 'BG02'),
('HA-2025-00237', 'HH-00015', '2025-08-12', 'HousingPlacement', 'APR', '2025-09-01', 4, 10000, '2025-07-22', 'BG08'),
('HA-2025-00238', 'HH-00140', '2025-08-12', 'HomeRepair', 'APR', '2025-09-01', 1, 27000, '2025-07-18', 'BG01'),
('HA-2025-00239', 'HH-00082', '2025-08-13', 'HousingPlacement', 'REJ', '2025-09-08', 2, NULL, NULL, 'BG01'),
('HA-2025-00240', 'HH-00142', '2025-08-13', 'HomeRepair', 'APR', '2025-09-02', 6, 4500, '2025-06-30', 'BG04'),
('HA-2025-00241', 'HH-00074', '2025-08-15', 'HousingPlacement', 'APR', '2025-08-24', 3, 18000, '2025-08-14', 'BG01'),
('HA-2025-00242', 'HH-00161', '2025-08-17', 'HousingPlacement', 'REJ', '2025-09-03', 2, 15000, '2025-07-03', 'BG05'),
('HA-2025-00243', 'HH-00115', '2025-08-18', 'HomeRepair', 'APR', '2025-09-14', 5, 7000, '2025-08-07', 'BG05'),
('HA-2025-00244', 'HH-00027', '2025-08-21', 'HomeRepair', 'URV', NULL, 7, 13500, '2025-07-15', 'BG06'),
('HA-2025-00245', 'HH-00044', '2025-08-21', 'HomeRepair', 'APR', '2025-09-03', 3, 0, '2025-07-08', 'BG07'),
('HA-2025-00246', 'HH-00167', '2025-08-22', 'HomeRepair', 'APR', '2025-09-05', 3, 10500, '2025-08-20', 'BG08'),
('HA-2025-00247', 'HH-00040', '2025-08-22', 'HousingPlacement', 'APR', '2025-08-31', 3, 9250, '2025-08-08', 'BG02'),
('HA-2025-00248', 'HH-00038', '2025-08-23', 'HousingPlacement', 'URV', NULL, 6, 6500, '2025-08-09', 'BG04'),
('HA-2025-00249', 'HH-00097', '2025-08-24', 'HomeRepair', 'APR', '2025-10-27', 3, 12000, '2025-08-13', 'BG03'),
('HA-2025-00250', 'HH-00032', '2025-08-25', 'HomeRepair', 'APR', '2025-09-09', 7, NULL, NULL, 'BG01'),
('HA-2025-00251', 'HH-00039', '2025-08-25', 'HousingPlacement', 'APR', '2025-09-16', 7, 10500, '2025-08-23', 'BG02'),
('HA-2025-00252', 'HH-00075', '2025-08-26', 'HousingPlacement', 'WDR', NULL, 6, 15250, '2025-08-21', 'BG01'),
('HA-2025-00253', 'HH-00229', '2025-08-26', 'HomeRepair', 'REJ', '2025-09-27', 7, 0, '2025-07-30', 'BG03'),
('HA-2025-00254', 'HH-00110', '2025-08-27', 'HomeRepair', 'URV', NULL, 7, 7000, '2025-07-24', 'BG02'),
('HA-2025-00255', 'HH-00225', '2025-08-30', 'HousingPlacement', 'REJ', '2025-09-09', 3, 18500, '2025-08-27', 'BG03'),
('HA-2025-00256', 'HH-00085', '2025-08-30', 'HomeRepair', 'APR', '2025-09-06', 8, 26000, '2025-08-10', 'BG02'),
('HA-2025-00257', 'HH-00182', '2025-08-31', 'HousingPlacement', 'APR', '2025-10-05', 4, 23500, '2025-08-21', 'BG07'),
('HA-2025-00258', 'HH-00182', '2025-09-01', 'HousingPlacement', 'APR', '2025-09-28', 4, 21000, '2025-08-17', 'BG07'),
('HA-2025-00259', 'HH-00118', '2025-09-03', 'HousingPlacement', 'APR', '2025-10-04', 2, 6050, '2025-08-17', 'BG01'),
('HA-2025-00260', 'HH-00004', '2025-09-03', 'HousingPlacement', 'REJ', '2025-09-23', 4, 3750, '2025-08-23', 'BG07'),
('HA-2025-00261', 'HH-00199', '2025-09-04', 'HomeRepair', 'APR', '2025-09-24', 6, 11500, '2025-08-26', 'BG03'),
('HA-2025-00262', 'HH-00183', '2025-09-05', 'HomeRepair', 'APR', '2025-09-16', 6, 11500, '2025-09-03', 'BG05'),
('HA-2025-00263', 'HH-00040', '2025-09-06', 'HousingPlacement', 'APR', '2025-09-16', 2, 8750, '2025-08-02', 'BG05'),
('HA-2025-00264', 'HH-00199', '2025-09-06', 'HousingPlacement', 'APR', '2025-09-18', 5, 13000, '2025-08-04', 'BG03'),
('HA-2025-00265', 'HH-00214', '2025-09-08', 'HomeRepair', 'REJ', '2025-11-03', 6, 5800, '2025-08-27', 'BG05'),
('HA-2025-00266', 'HH-00034', '2025-09-08', 'HomeRepair', 'APR', '2025-10-08', 4, 4300, '2025-07-29', 'BG05'),
('HA-2025-00267', 'HH-00096', '2025-09-09', 'HousingPlacement', 'APR', '2025-09-24', 3, 3300, '2025-07-27', 'BG04'),
('HA-2025-00268', 'HH-00178', '2025-09-09', 'HomeRepair', 'REJ', '2025-09-18', 4, 16000, '2025-07-28', 'BG02'),
('HA-2025-00269', 'HH-00160', '2025-09-10', 'HomeRepair', 'APR', '2025-10-09', 3, 19000, '2025-09-01', 'BG03'),
('HA-2025-00270', 'HH-00072', '2025-09-11', 'HousingPlacement', 'APR', '2025-10-01', 2, 3750, '2025-08-18', 'BG05'),
('HA-2025-00271', 'HH-00231', '2025-09-12', 'HousingPlacement', 'URV', NULL, 6, NULL, NULL, 'BG05'),
('HA-2025-00272', 'HH-00200', '2025-09-12', 'HousingPlacement', 'APR', '2025-11-07', 3, 11500, '2025-08-05', 'BG05'),
('HA-2025-00273', 'HH-00077', '2025-09-13', 'HomeRepair', 'URV', NULL, 5, 26000, '2025-08-18', 'BG01'),
('HA-2025-00274', 'HH-00030', '2025-09-13', 'HomeRepair', 'WDR', NULL, 4, 6750, '2025-08-19', 'BG05'),
('HA-2025-00275', 'HH-00003', '2025-09-13', 'HomeRepair', 'APR', '2025-11-09', 5, 7000, '2025-08-26', 'BG01'),
('HA-2025-00276', 'HH-00142', '2025-09-15', 'HousingPlacement', 'APR', '2025-09-26', 5, 4000, '2025-08-27', 'BG04'),
('HA-2025-00277', 'HH-00104', '2025-09-16', 'HomeRepair', 'REJ', '2025-09-29', 3, 7500, '2025-08-19', 'BG04'),
('HA-2025-00278', 'HH-00037', '2025-09-18', 'HomeRepair', 'APR', '2025-10-06', 4, 4800, '2025-08-26', 'BG04'),
('HA-2025-00279', 'HH-00111', '2025-09-19', 'HousingPlacement', 'WDR', NULL, 3, 6500, '2025-08-15', 'BG02'),
('HA-2025-00280', 'HH-00106', '2025-09-19', 'HousingPlacement', 'REJ', '2025-10-07', 4, 16000, '2025-08-06', 'BG01'),
('HA-2025-00281', 'HH-00018', '2025-09-20', 'HousingPlacement', 'APR', '2025-10-08', 2, 10750, '2025-08-09', 'BG06'),
('HA-2025-00282', 'HH-00124', '2025-09-20', 'HousingPlacement', 'APR', '2025-10-08', 4, 13000, '2025-08-14', 'BG02'),
('HA-2025-00283', 'HH-00230', '2025-09-22', 'HousingPlacement', 'APR', '2025-10-22', 6, NULL, NULL, 'BG07'),
('HA-2025-00284', 'HH-00110', '2025-09-26', 'HousingPlacement', 'APR', '2025-10-24', 7, 7000, '2025-09-14', 'BG02'),
('HA-2025-00285', 'HH-00170', '2025-09-27', 'HomeRepair', 'APR', '2025-10-21', 3, 13500, '2025-09-13', 'BG04'),
('HA-2025-00286', 'HH-00154', '2025-09-28', 'HomeRepair', 'APR', '2025-10-25', 6, 14000, '2025-09-08', 'BG04'),
('HA-2025-00287', 'HH-00088', '2025-09-28', 'HomeRepair', 'APR', '2025-10-13', 8, 13500, '2025-09-03', 'BG01'),
('HA-2025-00288', 'HH-00018', '2025-09-28', 'HousingPlacement', 'URV', NULL, 3, 10750, '2025-09-19', 'BG06'),
('HA-2025-00289', 'HH-00138', '2025-10-02', 'HousingPlacement', 'APR', '2025-10-26', 6, 0, '2025-09-17', 'BG04'),
('HA-2025-00290', 'HH-00159', '2025-10-02', 'HousingPlacement', 'APR', '2025-10-20', 5, 11000, '2025-08-31', 'BG02'),
('HA-2025-00291', 'HH-00112', '2025-10-02', 'HomeRepair', 'URV', NULL, 4, 8500, '2025-09-12', 'BG01'),
('HA-2025-00292', 'HH-00141', '2025-10-03', 'HomeRepair', 'APR', '2025-10-27', 6, 21500, '2025-09-29', 'BG04'),
('HA-2025-00293', 'HH-00235', '2025-10-04', 'HomeRepair', 'APR', '2025-10-26', 7, 13500, '2025-09-03', 'BG02'),
('HA-2025-00294', 'HH-00137', '2025-10-07', 'HousingPlacement', 'APR', '2025-11-09', 5, 9500, '2025-09-26', 'BG01'),
('HA-2025-00295', 'HH-00169', '2025-10-09', 'HomeRepair', 'WDR', NULL, 4, 0, '2025-08-30', 'BG01'),
('HA-2025-00296', 'HH-00062', '2025-10-10', 'HousingPlacement', 'APR', '2025-11-22', 7, 22500, '2025-09-27', 'BG01'),
('HA-2025-00297', 'HH-00105', '2025-10-11', 'HomeRepair', 'WDR', NULL, 1, 6050, '2025-09-25', 'BG04'),
('HA-2025-00298', 'HH-00115', '2025-10-12', 'HousingPlacement', 'APR', '2025-11-08', 5, 6500, '2025-08-29', 'BG05'),
('HA-2025-00299', 'HH-00188', '2025-10-15', 'HomeRepair', 'APR', '2025-10-31', 2, NULL, NULL, 'BG05'),
('HA-2025-00300', 'HH-00177', '2025-10-17', 'HousingPlacement', 'APR', '2025-11-25', 7, 15500, '2025-09-29', 'BG02');

INSERT INTO applications (app_no, hh_no, appdate, aidtype, statcode, decdate, hhsize, income, incdate, brgycode) VALUES
('HA-2025-00301', 'HH-00193', '2025-10-18', 'HousingPlacement', 'APR', '2025-11-27', 3, 10000, '2025-09-14', 'BG08'),
('HA-2025-00302', 'HH-00195', '2025-10-18', 'HousingPlacement', 'APR', '2025-10-27', 5, 9500, '2025-10-03', 'BG04'),
('HA-2025-00303', 'HH-00126', '2025-10-19', 'HousingPlacement', 'APR', '2025-11-09', 4, 10500, '2025-09-05', 'BG02'),
('HA-2025-00304', 'HH-00094', '2025-10-20', 'HomeRepair', 'APR', '2025-11-03', 1, NULL, NULL, 'BG08'),
('HA-2025-00305', 'HH-00213', '2025-10-21', 'HomeRepair', 'REJ', '2025-12-14', 6, 8050, '2025-10-11', 'BG04'),
('HA-2025-00306', 'HH-00164', '2025-10-23', 'HomeRepair', 'APR', '2025-12-12', 4, 12000, '2025-09-25', 'BG05'),
('HA-2025-00307', 'HH-00181', '2025-10-24', 'HousingPlacement', 'APR', '2025-11-28', 3, 0, '2025-09-20', 'BG04'),
('HA-2025-00308', 'HH-00087', '2025-10-27', 'HomeRepair', 'REJ', '2025-11-09', 5, 11000, '2025-10-17', 'BG01'),
('HA-2025-00309', 'HH-00011', '2025-10-28', 'HomeRepair', 'APR', '2025-11-22', 3, 16500, '2025-10-17', 'BG03'),
('HA-2025-00310', 'HH-00174', '2025-10-29', 'HousingPlacement', 'REJ', '2025-11-06', 4, 22000, '2025-09-21', 'BG02'),
('HA-2025-00311', 'HH-00167', '2025-10-29', 'HousingPlacement', 'REJ', '2025-12-21', 3, 11000, '2025-10-19', 'BG08'),
('HA-2025-00312', 'HH-00145', '2025-11-01', 'HomeRepair', 'APR', '2025-11-12', 2, 0, '2025-10-12', 'BG05'),
('HA-2025-00313', 'HH-00015', '2025-11-03', 'HousingPlacement', 'APR', '2025-11-23', 4, 9000, '2025-10-18', 'BG08'),
('HA-2025-00314', 'HH-00096', '2025-11-05', 'HousingPlacement', 'APR', '2025-12-03', 4, 4800, '2025-09-21', 'BG04'),
('HA-2025-00315', 'HH-00203', '2025-11-10', 'HomeRepair', 'APR', '2025-11-19', 6, 13500, '2025-10-03', 'BG01'),
('HA-2025-00316', 'HH-00028', '2025-11-10', 'HousingPlacement', 'APR', '2025-12-12', 3, 15500, '2025-10-15', 'BG01'),
('HA-2025-00317', 'HH-00004', '2025-11-11', 'HomeRepair', 'APR', '2025-12-07', 5, 3250, '2025-10-16', 'BG03'),
('HA-2025-00318', 'HH-00214', '2025-11-11', 'HousingPlacement', 'APR', '2025-12-12', 7, 5300, '2025-11-02', 'BG05'),
('HA-2025-00319', 'HH-00071', '2025-11-12', 'HousingPlacement', 'APR', '2025-12-06', 5, 20500, '2025-10-10', 'BG06'),
('HA-2025-00320', 'HH-00022', '2025-11-14', 'HomeRepair', 'APR', '2025-11-30', 3, 2500, '2025-10-21', 'BG06'),
('HA-2025-00321', 'HH-00092', '2025-11-15', 'HousingPlacement', 'APR', '2026-01-10', 5, 4300, '2025-11-13', 'BG04'),
('HA-2025-00322', 'HH-00059', '2025-11-15', 'HomeRepair', 'APR', '2025-12-18', 2, 10500, '2025-10-15', 'BG01'),
('HA-2025-00323', 'HH-00120', '2025-11-16', 'HomeRepair', 'APR', '2025-11-29', 4, 10000, '2025-11-16', 'BG02'),
('HA-2025-00324', 'HH-00122', '2025-11-18', 'HousingPlacement', 'REJ', '2025-11-25', 5, 14250, '2025-11-05', 'BG05'),
('HA-2025-00325', 'HH-00006', '2025-11-21', 'HomeRepair', 'APR', '2025-12-24', 3, NULL, NULL, 'BG06'),
('HA-2025-00326', 'HH-00080', '2025-11-22', 'HousingPlacement', 'APR', '2025-12-27', 5, 0, '2025-10-16', 'BG03'),
('HA-2025-00327', 'HH-00143', '2025-11-26', 'HousingPlacement', 'REJ', '2025-12-05', 4, 5000, '2025-11-08', 'BG03'),
('HA-2025-00328', 'HH-00162', '2025-11-27', 'HousingPlacement', 'REJ', '2025-12-28', 4, 26250, '2025-10-26', 'BG06'),
('HA-2025-00329', 'HH-00017', '2025-11-30', 'HousingPlacement', 'REJ', '2026-01-20', 1, 18000, '2025-11-26', 'BG02'),
('HA-2025-00330', 'HH-00148', '2025-11-30', 'HomeRepair', 'APR', '2025-12-28', 3, 4550, '2025-11-12', 'BG02'),
('HA-2025-00331', 'HH-00226', '2025-12-04', 'HomeRepair', 'WDR', NULL, 3, 18250, '2025-11-27', 'BG01'),
('HA-2025-00332', 'HH-00176', '2025-12-05', 'HousingPlacement', 'APR', '2026-01-05', 3, 16500, '2025-10-27', 'BG01'),
('HA-2025-00333', 'HH-00123', '2025-12-07', 'HousingPlacement', 'SUB', NULL, 6, 8550, '2025-11-13', 'BG03'),
('HA-2025-00334', 'HH-00165', '2025-12-08', 'HomeRepair', 'SUB', NULL, 1, 5000, '2025-12-07', 'BG06'),
('HA-2025-00335', 'HH-00139', '2025-12-08', 'HousingPlacement', 'APR', '2025-12-23', 8, 26500, '2025-10-26', 'BG02'),
('HA-2025-00336', 'HH-00117', '2025-12-08', 'HomeRepair', 'APR', '2026-01-09', 6, 4000, '2025-11-27', 'BG01'),
('HA-2025-00337', 'HH-00232', '2025-12-09', 'HousingPlacement', 'REJ', '2026-01-03', 5, 18500, '2025-12-06', 'BG06'),
('HA-2025-00338', 'HH-00225', '2025-12-11', 'HousingPlacement', 'URV', NULL, 3, 18000, '2025-11-05', 'BG03'),
('HA-2025-00339', 'HH-00080', '2025-12-14', 'HousingPlacement', 'APR', '2025-12-24', 5, 0, '2025-12-11', 'BG03'),
('HA-2025-00340', 'HH-00181', '2025-12-16', 'HousingPlacement', 'APR', '2025-12-28', 4, 0, '2025-11-24', 'BG04'),
('HA-2025-00341', 'HH-00008', '2025-12-18', 'HomeRepair', 'APR', '2026-02-14', 1, 7000, '2025-12-12', 'BG02'),
('HA-2025-00342', 'HH-00123', '2025-12-19', 'HousingPlacement', 'WDR', NULL, 5, 8050, '2025-11-18', 'BG03'),
('HA-2025-00343', 'HH-00200', '2025-12-20', 'HousingPlacement', 'APR', '2026-02-20', 5, 10500, '2025-12-03', 'BG05'),
('HA-2025-00344', 'HH-00162', '2025-12-21', 'HomeRepair', 'APR', '2026-02-07', 4, 27250, '2025-11-11', 'BG06'),
('HA-2025-00345', 'HH-00202', '2025-12-22', 'HomeRepair', 'APR', '2026-01-21', 3, 15000, '2025-11-09', 'BG04'),
('HA-2025-00346', 'HH-00164', '2025-12-25', 'HousingPlacement', 'APR', '2026-01-14', 5, 12500, '2025-12-24', 'BG05'),
('HA-2025-00347', 'HH-00025', '2025-12-25', 'HousingPlacement', 'APR', '2026-01-11', 6, 7500, '2025-12-20', 'BG02'),
('HA-2025-00348', 'HH-00150', '2025-12-26', 'HousingPlacement', 'APR', '2026-01-03', 5, 4000, '2025-12-12', 'BG01'),
('HA-2025-00349', 'HH-00027', '2025-12-27', 'HousingPlacement', 'APR', '2026-01-13', 7, 14500, '2025-12-24', 'BG06'),
('HA-2025-00350', 'HH-00235', '2025-12-30', 'HomeRepair', 'APR', '2026-02-02', 7, 12000, '2025-11-16', 'BG02'),
('HA-2026-00351', 'HH-00156', '2026-01-03', 'HousingPlacement', 'APR', '2026-03-06', 3, 15500, '2026-01-01', 'BG03'),
('HA-2026-00352', 'HH-00221', '2026-01-05', 'HousingPlacement', 'APR', '2026-01-31', 5, 15500, '2025-12-31', 'BG02'),
('HA-2026-00353', 'HH-00087', '2026-01-06', 'HomeRepair', 'APR', '2026-02-02', 4, 10500, '2025-12-14', 'BG01'),
('HA-2026-00354', 'HH-00235', '2026-01-08', 'HousingPlacement', 'URV', NULL, 7, 13500, '2025-11-26', 'BG01'),
('HA-2026-00355', 'HH-00164', '2026-01-09', 'HousingPlacement', 'APR', '2026-01-16', 6, 12500, '2025-12-28', 'BG05'),
('HA-2026-00356', 'HH-00074', '2026-01-09', 'HousingPlacement', 'APR', '2026-01-17', 4, 18000, '2025-12-08', 'BG01'),
('HA-2026-00357', 'HH-00125', '2026-01-10', 'HomeRepair', 'REJ', '2026-01-26', 3, 2500, '2025-12-05', 'BG04'),
('HA-2026-00358', 'HH-00016', '2026-01-11', 'HousingPlacement', 'APR', '2026-01-20', 6, 26500, '2025-12-16', 'BG04'),
('HA-2026-00359', 'HH-00047', '2026-01-12', 'HomeRepair', 'APR', '2026-03-18', 7, 6750, '2025-12-24', 'BG08'),
('HA-2026-00360', 'HH-00131', '2026-01-16', 'HousingPlacement', 'APR', '2026-01-27', 4, 19000, '2025-12-12', 'BG02'),
('HA-2026-00361', 'HH-00029', '2026-01-19', 'HomeRepair', 'APR', '2026-02-28', 5, 27000, '2026-01-08', 'BG01'),
('HA-2026-00362', 'HH-00060', '2026-01-21', 'HomeRepair', 'APR', '2026-03-16', 3, 13500, '2025-12-28', 'BG02'),
('HA-2026-00363', 'HH-00122', '2026-01-23', 'HomeRepair', 'WDR', NULL, 5, 13750, '2026-01-13', 'BG05'),
('HA-2026-00364', 'HH-00063', '2026-01-23', 'HomeRepair', 'APR', '2026-02-27', 5, 6750, '2026-01-19', 'BG02'),
('HA-2026-00365', 'HH-00196', '2026-01-24', 'HomeRepair', 'APR', '2026-01-31', 4, 11500, '2025-12-10', 'BG02'),
('HA-2026-00366', 'HH-00089', '2026-01-24', 'HousingPlacement', 'APR', '2026-02-10', 4, 2000, '2026-01-13', 'BG02'),
('HA-2026-00367', 'HH-00202', '2026-01-24', 'HousingPlacement', 'APR', '2026-03-19', 4, 15000, '2026-01-14', 'BG04'),
('HA-2026-00368', 'HH-00061', '2026-01-25', 'HousingPlacement', 'APR', '2026-02-25', 3, NULL, NULL, 'BG01'),
('HA-2026-00369', 'HH-00093', '2026-01-28', 'HousingPlacement', 'APR', '2026-02-14', 6, 7000, '2025-12-18', 'BG02'),
('HA-2026-00370', 'HH-00126', '2026-01-28', 'HousingPlacement', 'APR', '2026-03-03', 4, 12000, '2025-12-20', 'BG02'),
('HA-2026-00371', 'HH-00081', '2026-01-30', 'HousingPlacement', 'APR', '2026-02-14', 2, 17500, '2026-01-16', 'BG02'),
('HA-2026-00372', 'HH-00209', '2026-02-02', 'HousingPlacement', 'APR', '2026-02-14', 3, 9250, '2025-12-20', 'BG04'),
('HA-2026-00373', 'HH-00078', '2026-02-03', 'HousingPlacement', 'APR', '2026-02-11', 5, 8500, '2025-12-20', 'BG06'),
('HA-2026-00374', 'HH-00020', '2026-02-03', 'HomeRepair', 'REJ', '2026-02-12', 5, 16000, '2026-01-07', 'BG01'),
('HA-2026-00375', 'HH-00078', '2026-02-04', 'HousingPlacement', 'WDR', NULL, 5, 10000, '2026-01-31', 'BG06'),
('HA-2026-00376', 'HH-00209', '2026-02-05', 'HomeRepair', 'REJ', '2026-03-04', 3, 10250, '2026-01-07', 'BG04'),
('HA-2026-00377', 'HH-00151', '2026-02-05', 'HousingPlacement', 'APR', '2026-02-13', 5, 9000, '2026-02-03', 'BG02'),
('HA-2026-00378', 'HH-00147', '2026-02-05', 'HomeRepair', 'REJ', '2026-04-03', 2, 26500, '2026-01-27', 'BG01'),
('HA-2026-00379', 'HH-00199', '2026-02-06', 'HousingPlacement', 'APR', '2026-03-28', 5, 13000, '2026-01-23', 'BG03'),
('HA-2026-00380', 'HH-00223', '2026-02-06', 'HousingPlacement', 'URV', NULL, 4, NULL, NULL, 'BG04'),
('HA-2026-00381', 'HH-00095', '2026-02-08', 'HousingPlacement', 'APR', '2026-02-28', 5, 12250, '2026-01-27', 'BG02'),
('HA-2026-00382', 'HH-00086', '2026-02-10', 'HousingPlacement', 'REJ', '2026-03-26', 4, 13500, '2026-01-09', 'BG04'),
('HA-2026-00383', 'HH-00188', '2026-02-11', 'HousingPlacement', 'APR', '2026-02-27', 2, NULL, NULL, 'BG05'),
('HA-2026-00384', 'HH-00025', '2026-02-12', 'HomeRepair', 'APR', '2026-03-12', 5, 7000, '2026-02-06', 'BG02'),
('HA-2026-00385', 'HH-00002', '2026-02-14', 'HousingPlacement', 'URV', NULL, 4, 12500, '2026-02-08', 'BG01'),
('HA-2026-00386', 'HH-00209', '2026-02-14', 'HousingPlacement', 'APR', '2026-03-12', 3, 9250, '2026-02-12', 'BG04'),
('HA-2026-00387', 'HH-00202', '2026-02-15', 'HomeRepair', 'APR', '2026-03-05', 4, 15000, '2026-02-13', 'BG04'),
('HA-2026-00388', 'HH-00117', '2026-02-15', 'HousingPlacement', 'APR', '2026-03-31', 6, 2500, '2026-01-30', 'BG01'),
('HA-2026-00389', 'HH-00135', '2026-02-16', 'HomeRepair', 'URV', NULL, 4, 4000, '2026-01-13', 'BG03'),
('HA-2026-00390', 'HH-00010', '2026-02-19', 'HomeRepair', 'APR', '2026-03-19', 8, 0, '2026-01-11', 'BG01'),
('HA-2026-00391', 'HH-00009', '2026-02-21', 'HousingPlacement', 'URV', NULL, 6, 12000, '2026-01-12', 'BG06'),
('HA-2026-00392', 'HH-00007', '2026-02-22', 'HousingPlacement', 'APR', '2026-03-04', 5, 11500, '2026-01-14', 'BG01'),
('HA-2026-00393', 'HH-00170', '2026-02-24', 'HomeRepair', 'APR', '2026-03-20', 1, 14500, '2026-02-05', 'BG04'),
('HA-2026-00394', 'HH-00212', '2026-02-26', 'HomeRepair', 'URV', NULL, 1, 15500, '2026-01-26', 'BG03'),
('HA-2026-00395', 'HH-00184', '2026-02-26', 'HousingPlacement', 'APR', '2026-04-26', 6, 16500, '2026-02-19', 'BG01'),
('HA-2026-00396', 'HH-00120', '2026-02-28', 'HousingPlacement', 'APR', '2026-03-26', 5, 10500, '2026-02-28', 'BG02'),
('HA-2026-00397', 'HH-00047', '2026-02-28', 'HomeRepair', 'APR', '2026-03-09', 7, 6750, '2026-01-24', 'BG08'),
('HA-2026-00398', 'HH-00148', '2026-03-01', 'HomeRepair', 'APR', '2026-03-21', 4, 4550, '2026-01-25', 'BG02'),
('HA-2026-00399', 'HH-00008', '2026-03-01', 'HousingPlacement', 'APR', '2026-03-23', 1, 7000, '2026-01-23', 'BG01'),
('HA-2026-00400', 'HH-00157', '2026-03-02', 'HomeRepair', 'URV', NULL, 5, 10500, '2026-02-13', 'BG01');

INSERT INTO applications (app_no, hh_no, appdate, aidtype, statcode, decdate, hhsize, income, incdate, brgycode) VALUES
('HA-2026-00401', 'HH-00066', '2026-03-04', 'HousingPlacement', 'APR', '2026-03-30', 5, 13750, '2026-02-06', 'BG01'),
('HA-2026-00402', 'HH-00094', '2026-03-04', 'HousingPlacement', 'REJ', '2026-03-15', 1, NULL, NULL, 'BG08'),
('HA-2026-00403', 'HH-00212', '2026-03-04', 'HousingPlacement', 'APR', '2026-03-13', 1, 14500, '2026-02-19', 'BG03'),
('HA-2026-00404', 'HH-00171', '2026-03-08', 'HomeRepair', 'APR', '2026-03-28', 4, 12000, '2026-02-06', 'BG05'),
('HA-2026-00405', 'HH-00212', '2026-03-09', 'HousingPlacement', 'APR', '2026-04-12', 1, 16000, '2026-02-18', 'BG03'),
('HA-2026-00406', 'HH-00208', '2026-03-11', 'HomeRepair', 'APR', '2026-04-02', 3, 3500, '2026-03-11', 'BG07'),
('HA-2026-00407', 'HH-00106', '2026-03-12', 'HousingPlacement', 'APR', '2026-04-09', 4, 15500, '2026-02-26', 'BG01'),
('HA-2026-00408', 'HH-00059', '2026-03-14', 'HomeRepair', 'APR', '2026-04-05', 1, 9500, '2026-02-27', 'BG01'),
('HA-2026-00409', 'HH-00142', '2026-03-18', 'HousingPlacement', 'SUB', NULL, 6, 2000, '2026-02-06', 'BG04'),
('HA-2026-00410', 'HH-00102', '2026-03-19', 'HousingPlacement', 'REJ', '2026-04-25', 3, 23500, '2026-03-12', 'BG03'),
('HA-2026-00411', 'HH-00209', '2026-03-19', 'HomeRepair', 'SUB', NULL, 3, 8750, '2026-03-03', 'BG04'),
('HA-2026-00412', 'HH-00011', '2026-03-22', 'HomeRepair', 'REJ', '2026-04-14', 3, 18000, '2026-03-06', 'BG03'),
('HA-2026-00413', 'HH-00149', '2026-03-23', 'HousingPlacement', 'WDR', NULL, 7, 4500, '2026-03-11', 'BG04'),
('HA-2026-00414', 'HH-00066', '2026-03-23', 'HousingPlacement', 'REJ', '2026-05-27', 5, 13750, '2026-03-09', 'BG01'),
('HA-2026-00415', 'HH-00201', '2026-03-24', 'HomeRepair', 'APR', '2026-04-04', 5, NULL, NULL, 'BG01'),
('HA-2026-00416', 'HH-00175', '2026-03-24', 'HousingPlacement', 'APR', '2026-04-26', 5, 6300, '2026-03-14', 'BG02'),
('HA-2026-00417', 'HH-00051', '2026-03-25', 'HomeRepair', 'APR', '2026-04-18', 5, 18500, '2026-03-03', 'BG01'),
('HA-2026-00418', 'HH-00194', '2026-03-27', 'HousingPlacement', 'REJ', '2026-04-20', 5, 18000, '2026-03-08', 'BG03'),
('HA-2026-00419', 'HH-00097', '2026-03-28', 'HousingPlacement', 'APR', '2026-04-08', 2, 10500, '2026-03-11', 'BG03'),
('HA-2026-00420', 'HH-00035', '2026-03-29', 'HousingPlacement', 'APR', '2026-05-05', 3, 10500, '2026-02-21', 'BG08'),
('HA-2026-00421', 'HH-00123', '2026-03-30', 'HomeRepair', 'REJ', '2026-04-15', 5, 9050, '2026-02-15', 'BG03'),
('HA-2026-00422', 'HH-00119', '2026-03-31', 'HomeRepair', 'APR', '2026-04-13', 4, 13000, '2026-03-19', 'BG02'),
('HA-2026-00423', 'HH-00031', '2026-04-02', 'HousingPlacement', 'APR', '2026-05-06', 5, 6500, '2026-02-16', 'BG04'),
('HA-2026-00424', 'HH-00015', '2026-04-03', 'HousingPlacement', 'REJ', '2026-05-05', 3, 9000, '2026-03-07', 'BG08'),
('HA-2026-00425', 'HH-00149', '2026-04-06', 'HomeRepair', 'REJ', '2026-06-09', 8, 3000, '2026-03-16', 'BG04'),
('HA-2026-00426', 'HH-00014', '2026-04-07', 'HousingPlacement', 'APR', '2026-04-15', 8, NULL, NULL, 'BG07'),
('HA-2026-00427', 'HH-00071', '2026-04-09', 'HousingPlacement', 'APR', '2026-05-11', 6, 22000, '2026-03-20', 'BG07'),
('HA-2026-00428', 'HH-00200', '2026-04-10', 'HousingPlacement', 'APR', '2026-05-01', 4, 10500, '2026-03-05', 'BG05'),
('HA-2026-00429', 'HH-00085', '2026-04-11', 'HousingPlacement', 'URV', NULL, 7, 26000, '2026-03-28', 'BG02'),
('HA-2026-00430', 'HH-00133', '2026-04-12', 'HomeRepair', 'REJ', '2026-05-16', 4, 5550, '2026-04-07', 'BG01'),
('HA-2026-00431', 'HH-00118', '2026-04-13', 'HousingPlacement', 'URV', NULL, 4, 6050, '2026-03-18', 'BG01'),
('HA-2026-00432', 'HH-00063', '2026-04-14', 'HousingPlacement', 'URV', NULL, 6, 5250, '2026-03-07', 'BG02'),
('HA-2026-00433', 'HH-00183', '2026-04-19', 'HousingPlacement', 'APR', '2026-05-06', 5, 10500, '2026-03-27', 'BG05'),
('HA-2026-00434', 'HH-00118', '2026-04-21', 'HomeRepair', 'APR', '2026-05-17', 2, 6050, '2026-04-13', 'BG01'),
('HA-2026-00435', 'HH-00059', '2026-04-23', 'HomeRepair', 'APR', '2026-06-17', 2, 11000, '2026-03-11', 'BG01'),
('HA-2026-00436', 'HH-00122', '2026-04-24', 'HousingPlacement', 'APR', '2026-05-04', 4, 13250, '2026-03-27', 'BG05'),
('HA-2026-00437', 'HH-00085', '2026-04-26', 'HomeRepair', 'URV', NULL, 8, 27000, '2026-04-09', 'BG02'),
('HA-2026-00438', 'HH-00181', '2026-04-28', 'HomeRepair', 'APR', '2026-06-11', 4, 0, '2026-04-09', 'BG04'),
('HA-2026-00439', 'HH-00201', '2026-04-30', 'HousingPlacement', 'APR', '2026-05-17', 4, NULL, NULL, 'BG01'),
('HA-2026-00440', 'HH-00041', '2026-05-02', 'HousingPlacement', 'REJ', '2026-05-10', 4, NULL, NULL, 'BG06'),
('HA-2026-00441', 'HH-00224', '2026-05-05', 'HousingPlacement', 'APR', '2026-06-05', 4, 15000, '2026-04-11', 'BG03'),
('HA-2026-00442', 'HH-00216', '2026-05-05', 'HousingPlacement', 'APR', '2026-05-29', 5, 8300, '2026-04-07', 'BG02'),
('HA-2026-00443', 'HH-00173', '2026-05-08', 'HousingPlacement', 'APR', '2026-05-25', 7, 11500, '2026-04-26', 'BG04'),
('HA-2026-00444', 'HH-00094', '2026-05-09', 'HousingPlacement', 'URV', NULL, 1, NULL, NULL, 'BG08'),
('HA-2026-00445', 'HH-00073', '2026-05-10', 'HousingPlacement', 'APR', '2026-06-14', 3, 22500, '2026-04-24', 'BG06'),
('HA-2026-00446', 'HH-00092', '2026-05-10', 'HomeRepair', 'REJ', '2026-05-25', 4, 3300, '2026-03-30', 'BG04'),
('HA-2026-00447', 'HH-00235', '2026-05-12', 'HousingPlacement', 'APR', '2026-05-27', 6, 14500, '2026-05-05', 'BG02'),
('HA-2026-00448', 'HH-00128', '2026-05-13', 'HomeRepair', 'REJ', '2026-06-09', 4, 10750, '2026-05-11', 'BG02'),
('HA-2026-00449', 'HH-00087', '2026-05-14', 'HousingPlacement', 'APR', '2026-06-10', 4, 11000, '2026-04-07', 'BG01'),
('HA-2026-00450', 'HH-00043', '2026-05-22', 'HousingPlacement', 'APR', '2026-06-20', 4, 9000, '2026-05-02', 'BG07'),
('HA-2026-00451', 'HH-00089', '2026-05-23', 'HomeRepair', 'APR', '2026-05-30', 4, 3500, '2026-05-14', 'BG02'),
('HA-2026-00452', 'HH-00128', '2026-05-24', 'HomeRepair', 'APR', '2026-06-19', 5, 11750, '2026-05-02', 'BG02'),
('HA-2026-00453', 'HH-00124', '2026-05-24', 'HomeRepair', 'REJ', '2026-06-21', 4, 10500, '2026-05-13', 'BG02'),
('HA-2026-00454', 'HH-00138', '2026-05-28', 'HomeRepair', 'URV', NULL, 7, 0, '2026-05-09', 'BG04'),
('HA-2026-00455', 'HH-00133', '2026-05-31', 'HomeRepair', 'APR', '2026-06-07', 4, 5050, '2026-05-07', 'BG01'),
('HA-2026-00456', 'HH-00227', '2026-05-31', 'HomeRepair', 'REJ', '2026-06-24', 2, NULL, NULL, 'BG05'),
('HA-2026-00457', 'HH-00052', '2026-06-03', 'HousingPlacement', 'URV', NULL, 3, 26750, '2026-05-23', 'BG04'),
('HA-2026-00458', 'HH-00043', '2026-06-03', 'HomeRepair', 'APR', '2026-07-03', 4, 9000, '2026-05-27', 'BG07'),
('HA-2026-00459', 'HH-00006', '2026-06-04', 'HousingPlacement', 'REJ', '2026-06-19', 3, NULL, NULL, 'BG06'),
('HA-2026-00460', 'HH-00174', '2026-06-06', 'HousingPlacement', 'APR', '2026-06-26', 4, 22500, '2026-05-11', 'BG02'),
('HA-2026-00461', 'HH-00228', '2026-06-06', 'HousingPlacement', 'APR', '2026-07-09', 4, 5000, '2026-05-22', 'BG02'),
('HA-2026-00462', 'HH-00207', '2026-06-08', 'HousingPlacement', 'WDR', NULL, 3, 14500, '2026-06-07', 'BG08'),
('HA-2026-00463', 'HH-00191', '2026-06-08', 'HousingPlacement', 'APR', '2026-07-03', 5, 12000, '2026-05-11', 'BG04'),
('HA-2026-00464', 'HH-00147', '2026-06-09', 'HousingPlacement', 'URV', NULL, 2, 26000, '2026-05-04', 'BG01'),
('HA-2026-00465', 'HH-00114', '2026-06-10', 'HousingPlacement', 'REJ', '2026-06-20', 7, 4800, '2026-04-30', 'BG02'),
('HA-2026-00466', 'HH-00093', '2026-06-13', 'HomeRepair', 'APR', '2026-07-01', 5, 6500, '2026-06-12', 'BG02'),
('HA-2026-00467', 'HH-00083', '2026-06-13', 'HomeRepair', 'URV', NULL, 4, 26750, '2026-05-23', 'BG07'),
('HA-2026-00468', 'HH-00127', '2026-06-13', 'HousingPlacement', 'APR', '2026-06-30', 4, 8300, '2026-05-31', 'BG01'),
('HA-2026-00469', 'HH-00015', '2026-06-15', 'HousingPlacement', 'APR', '2026-07-20', 5, 10500, '2026-06-07', 'BG05'),
('HA-2026-00470', 'HH-00034', '2026-06-17', 'HousingPlacement', 'APR', '2026-07-07', 5, 4800, '2026-05-06', 'BG05'),
('HA-2026-00471', 'HH-00043', '2026-06-17', 'HomeRepair', 'REJ', '2026-07-28', 4, 11500, '2026-06-16', 'BG07'),
('HA-2026-00472', 'HH-00041', '2026-06-19', 'HomeRepair', 'APR', '2026-07-23', 4, NULL, NULL, 'BG06'),
('HA-2026-00473', 'HH-00072', '2026-06-20', 'HomeRepair', 'APR', '2026-07-01', 2, 4250, '2026-06-04', 'BG05'),
('HA-2026-00474', 'HH-00134', '2026-06-24', 'HousingPlacement', 'APR', '2026-07-03', 2, 0, '2026-06-05', 'BG05'),
('HA-2026-00475', 'HH-00094', '2026-06-26', 'HousingPlacement', 'APR', '2026-07-24', 1, NULL, NULL, 'BG08'),
('HA-2026-00476', 'HH-00019', '2026-06-27', 'HousingPlacement', 'WDR', NULL, 3, NULL, NULL, 'BG02'),
('HA-2026-00477', 'HH-00220', '2026-06-30', 'HousingPlacement', 'APR', '2026-07-25', 2, 2500, '2026-05-28', 'BG03'),
('HA-2026-00478', 'HH-00197', '2026-07-02', 'HousingPlacement', 'APR', '2026-07-18', 5, 9000, '2026-05-29', 'BG06'),
('HA-2026-00479', 'HH-00100', '2026-07-05', 'HousingPlacement', 'APR', '2026-07-14', 3, 11000, '2026-06-30', 'BG01'),
('HA-2026-00480', 'HH-00030', '2026-07-05', 'HousingPlacement', 'APR', '2026-07-12', 4, 7750, '2026-06-22', 'BG05'),
('HA-2026-00481', 'HH-00183', '2026-07-07', 'HousingPlacement', 'REJ', '2026-08-17', 6, 9000, '2026-05-23', 'BG05'),
('HA-2026-00482', 'HH-00160', '2026-07-07', 'HomeRepair', 'APR', '2026-07-22', 3, 18000, '2026-07-04', 'BG03'),
('HA-2026-00483', 'HH-00155', '2026-07-08', 'HousingPlacement', 'APR', '2026-07-17', 2, 4800, '2026-06-02', 'BG02'),
('HA-2026-00484', 'HH-00153', '2026-07-08', 'HousingPlacement', 'APR', '2026-07-16', 7, 14000, '2026-06-15', 'BG01'),
('HA-2026-00485', 'HH-00232', '2026-07-10', 'HomeRepair', 'URV', NULL, 5, 18500, '2026-06-22', 'BG01'),
('HA-2026-00486', 'HH-00137', '2026-07-11', 'HomeRepair', 'APR', '2026-07-30', 4, 8000, '2026-05-29', 'BG01'),
('HA-2026-00487', 'HH-00159', '2026-07-14', 'HousingPlacement', 'APR', '2026-07-31', 5, 9000, '2026-06-14', 'BG02'),
('HA-2026-00488', 'HH-00116', '2026-07-14', 'HousingPlacement', 'SUB', NULL, 2, 0, '2026-06-27', 'BG05'),
('HA-2026-00489', 'HH-00088', '2026-07-16', 'HousingPlacement', 'REJ', '2026-08-15', 7, 13500, '2026-07-15', 'BG01'),
('HA-2026-00490', 'HH-00155', '2026-07-19', 'HousingPlacement', 'APR', '2026-08-06', 3, 4800, '2026-07-13', 'BG02'),
('HA-2026-00491', 'HH-00086', '2026-07-19', 'HousingPlacement', 'APR', '2026-08-03', 4, 12500, '2026-06-21', 'BG04'),
('HA-2026-00492', 'HH-00074', '2026-07-19', 'HousingPlacement', 'APR', '2026-08-19', 5, 18000, '2026-07-15', 'BG01'),
('HA-2026-00493', 'HH-00207', '2026-07-20', 'HomeRepair', 'APR', '2026-08-24', 4, 12000, '2026-06-25', 'BG08'),
('HA-2026-00494', 'HH-00061', '2026-07-21', 'HousingPlacement', 'APR', '2026-08-05', 4, NULL, NULL, 'BG01'),
('HA-2026-00495', 'HH-00201', '2026-07-21', 'HousingPlacement', 'REJ', '2026-09-20', 5, NULL, NULL, 'BG01'),
('HA-2026-00496', 'HH-00034', '2026-07-23', 'HomeRepair', 'APR', '2026-08-03', 6, 5300, '2026-06-27', 'BG05'),
('HA-2026-00497', 'HH-00197', '2026-07-23', 'HomeRepair', 'APR', '2026-09-21', 4, 10500, '2026-07-02', 'BG01'),
('HA-2026-00498', 'HH-00126', '2026-07-23', 'HousingPlacement', 'APR', '2026-08-07', 5, 13000, '2026-07-14', 'BG02'),
('HA-2026-00499', 'HH-00134', '2026-07-23', 'HomeRepair', 'APR', '2026-08-25', 3, 0, '2026-06-15', 'BG04'),
('HA-2026-00500', 'HH-00220', '2026-07-24', 'HousingPlacement', 'WDR', NULL, 1, 4500, '2026-06-18', 'BG03');

INSERT INTO applications (app_no, hh_no, appdate, aidtype, statcode, decdate, hhsize, income, incdate, brgycode) VALUES
('HA-2026-00501', 'HH-00046', '2026-07-25', 'HousingPlacement', 'REJ', '2026-08-05', 5, 12750, '2026-07-18', 'BG02'),
('HA-2026-00502', 'HH-00014', '2026-07-26', 'HousingPlacement', 'APR', '2026-08-15', 7, NULL, NULL, 'BG07'),
('HA-2026-00503', 'HH-00184', '2026-07-27', 'HousingPlacement', 'REJ', '2026-09-09', 6, 16000, '2026-06-29', 'BG01'),
('HA-2026-00504', 'HH-00094', '2026-07-27', 'HousingPlacement', 'APR', '2026-08-10', 1, NULL, NULL, 'BG08'),
('HA-2026-00505', 'HH-00059', '2026-07-28', 'HousingPlacement', 'APR', '2026-08-17', 2, 9500, '2026-06-17', 'BG01'),
('HA-2026-00506', 'HH-00152', '2026-07-29', 'HousingPlacement', 'APR', '2026-08-16', 2, 3250, '2026-06-21', 'BG01'),
('HA-2026-00507', 'HH-00177', '2026-07-29', 'HousingPlacement', 'APR', '2026-08-10', 7, 16000, '2026-06-21', 'BG01'),
('HA-2026-00508', 'HH-00160', '2026-07-31', 'HousingPlacement', 'APR', '2026-09-04', 4, 18000, '2026-07-29', 'BG03'),
('HA-2026-00509', 'HH-00033', '2026-08-02', 'HousingPlacement', 'REJ', '2026-08-16', 6, 12000, '2026-06-29', 'BG05'),
('HA-2026-00510', 'HH-00070', '2026-08-02', 'HousingPlacement', 'WDR', NULL, 3, 11500, '2026-07-02', 'BG02'),
('HA-2026-00511', 'HH-00042', '2026-08-03', 'HousingPlacement', 'APR', '2026-08-26', 5, 6500, '2026-06-29', 'BG02'),
('HA-2026-00512', 'HH-00209', '2026-08-03', 'HomeRepair', 'APR', '2026-08-16', 2, 8750, '2026-07-30', 'BG04'),
('HA-2026-00513', 'HH-00069', '2026-08-04', 'HousingPlacement', 'APR', '2026-08-15', 2, 9000, '2026-07-06', 'BG06'),
('HA-2026-00514', 'HH-00202', '2026-08-04', 'HousingPlacement', 'APR', '2026-08-30', 5, 15000, '2026-07-04', 'BG04'),
('HA-2026-00515', 'HH-00027', '2026-08-05', 'HousingPlacement', 'APR', '2026-08-23', 7, 14500, '2026-08-01', 'BG06'),
('HA-2026-00516', 'HH-00121', '2026-08-09', 'HousingPlacement', 'WDR', NULL, 1, 0, '2026-07-31', 'BG02'),
('HA-2026-00517', 'HH-00097', '2026-08-09', 'HomeRepair', 'APR', '2026-08-31', 2, 12500, '2026-07-03', 'BG04'),
('HA-2026-00518', 'HH-00032', '2026-08-11', 'HomeRepair', 'APR', '2026-08-21', 8, NULL, NULL, 'BG01'),
('HA-2026-00519', 'HH-00186', '2026-08-12', 'HomeRepair', 'APR', '2026-09-16', 5, 13500, '2026-07-14', 'BG01'),
('HA-2026-00520', 'HH-00101', '2026-08-13', 'HousingPlacement', 'APR', '2026-08-20', 4, 18000, '2026-07-13', 'BG04'),
('HA-2026-00521', 'HH-00082', '2026-08-15', 'HousingPlacement', 'REJ', '2026-09-14', 2, NULL, NULL, 'BG01'),
('HA-2026-00522', 'HH-00212', '2026-08-15', 'HomeRepair', 'APR', '2026-09-01', 1, 13500, '2026-07-13', 'BG03'),
('HA-2026-00523', 'HH-00021', '2026-08-19', 'HousingPlacement', 'APR', '2026-09-14', 6, 17500, '2026-08-14', 'BG02'),
('HA-2026-00524', 'HH-00058', '2026-08-20', 'HousingPlacement', 'APR', '2026-09-16', 6, 8300, '2026-07-29', 'BG03'),
('HA-2026-00525', 'HH-00127', '2026-08-22', 'HousingPlacement', 'APR', '2026-09-27', 3, 8300, '2026-08-05', 'BG01'),
('HA-2026-00526', 'HH-00075', '2026-08-22', 'HousingPlacement', 'APR', '2026-09-01', 6, 15750, '2026-08-14', 'BG01'),
('HA-2026-00527', 'HH-00009', '2026-08-22', 'HomeRepair', 'URV', NULL, 6, 12500, '2026-07-30', 'BG06'),
('HA-2026-00528', 'HH-00199', '2026-08-24', 'HomeRepair', 'APR', '2026-08-31', 5, 11500, '2026-08-19', 'BG03'),
('HA-2026-00529', 'HH-00201', '2026-08-26', 'HomeRepair', 'APR', '2026-09-06', 4, NULL, NULL, 'BG01'),
('HA-2026-00530', 'HH-00123', '2026-08-27', 'HousingPlacement', 'APR', '2026-09-23', 5, 9050, '2026-08-04', 'BG03'),
('HA-2026-00531', 'HH-00048', '2026-08-30', 'HousingPlacement', 'SUB', NULL, 3, 15250, '2026-07-19', 'BG05'),
('HA-2026-00532', 'HH-00196', '2026-08-31', 'HomeRepair', 'REJ', '2026-09-23', 4, 12000, '2026-08-03', 'BG02'),
('HA-2026-00533', 'HH-00053', '2026-08-31', 'HomeRepair', 'SUB', NULL, 4, 8800, '2026-07-29', 'BG03'),
('HA-2026-00534', 'HH-00048', '2026-09-01', 'HousingPlacement', 'APR', '2026-09-18', 4, 15250, '2026-08-19', 'BG05'),
('HA-2026-00535', 'HH-00195', '2026-09-02', 'HomeRepair', 'WDR', NULL, 4, 10500, '2026-07-24', 'BG04'),
('HA-2026-00536', 'HH-00167', '2026-09-04', 'HousingPlacement', 'SUB', NULL, 3, 10500, '2026-08-10', 'BG08'),
('HA-2026-00537', 'HH-00083', '2026-09-05', 'HomeRepair', 'URV', NULL, 5, 27250, '2026-08-29', 'BG07'),
('HA-2026-00538', 'HH-00053', '2026-09-05', 'HousingPlacement', 'APR', '2026-09-15', 3, 7800, '2026-08-31', 'BG03'),
('HA-2026-00539', 'HH-00017', '2026-09-06', 'HousingPlacement', 'SUB', NULL, 1, 19000, '2026-08-10', 'BG02'),
('HA-2026-00540', 'HH-00094', '2026-09-06', 'HousingPlacement', 'SUB', NULL, 1, NULL, NULL, 'BG08'),
('HA-2026-00541', 'HH-00210', '2026-09-08', 'HousingPlacement', 'URV', NULL, 4, 17500, '2026-09-08', 'BG02'),
('HA-2026-00542', 'HH-00056', '2026-09-08', 'HomeRepair', 'APR', '2026-09-22', 3, 16500, '2026-07-28', 'BG02'),
('HA-2026-00543', 'HH-00222', '2026-09-10', 'HomeRepair', 'APR', '2026-09-28', 6, 3500, '2026-08-18', 'BG02'),
('HA-2026-00544', 'HH-00172', '2026-09-11', 'HomeRepair', 'SUB', NULL, 2, 0, '2026-08-21', 'BG03'),
('HA-2026-00545', 'HH-00111', '2026-09-12', 'HomeRepair', 'APR', '2026-10-03', 3, 6500, '2026-08-12', 'BG02'),
('HA-2026-00546', 'HH-00060', '2026-09-14', 'HomeRepair', 'REJ', '2026-10-16', 4, 13500, '2026-09-13', 'BG02'),
('HA-2026-00547', 'HH-00037', '2026-09-15', 'HousingPlacement', 'APR', '2026-09-22', 5, 5800, '2026-08-22', 'BG04'),
('HA-2026-00548', 'HH-00194', '2026-09-15', 'HousingPlacement', 'SUB', NULL, 4, 18000, '2026-08-21', 'BG03'),
('HA-2026-00549', 'HH-00009', '2026-09-16', 'HomeRepair', 'APR', '2026-10-19', 5, 10500, '2026-08-19', 'BG06'),
('HA-2026-00550', 'HH-00076', '2026-09-20', 'HomeRepair', 'URV', NULL, 3, NULL, NULL, 'BG03'),
('HA-2026-00551', 'HH-00058', '2026-09-20', 'HousingPlacement', 'URV', NULL, 7, 7800, '2026-08-26', 'BG03'),
('HA-2026-00552', 'HH-00013', '2026-09-23', 'HousingPlacement', 'SUB', NULL, 6, 11500, '2026-09-13', 'BG02'),
('HA-2026-00553', 'HH-00208', '2026-09-24', 'HousingPlacement', 'URV', NULL, 3, 3500, '2026-08-31', 'BG07'),
('HA-2026-00554', 'HH-00051', '2026-09-25', 'HousingPlacement', 'APR', '2026-10-26', 6, 19500, '2026-09-21', 'BG01'),
('HA-2026-00555', 'HH-00214', '2026-09-25', 'HomeRepair', 'URV', NULL, 6, 5300, '2026-09-08', 'BG05'),
('HA-2026-00556', 'HH-00172', '2026-09-26', 'HomeRepair', 'SUB', NULL, 2, 0, '2026-08-30', 'BG01'),
('HA-2026-00557', 'HH-00083', '2026-09-28', 'HousingPlacement', 'APR', '2026-10-26', 3, 26750, '2026-08-22', 'BG07'),
('HA-2026-00558', 'HH-00146', '2026-09-28', 'HousingPlacement', 'REJ', '2026-10-10', 8, 3000, '2026-08-30', 'BG04'),
('HA-2026-00559', 'HH-00230', '2026-09-28', 'HomeRepair', 'URV', NULL, 5, NULL, NULL, 'BG07'),
('HA-2026-00560', 'HH-00214', '2026-09-29', 'HomeRepair', 'URV', NULL, 7, 5300, '2026-09-10', 'BG05'),
('HA-2026-00561', 'HH-00080', '2026-10-06', 'HousingPlacement', 'URV', NULL, 6, 0, '2026-09-16', 'BG03'),
('HA-2026-00562', 'HH-00177', '2026-10-07', 'HomeRepair', 'URV', NULL, 7, 15500, '2026-09-23', 'BG02'),
('HA-2026-00563', 'HH-00145', '2026-10-08', 'HousingPlacement', 'URV', NULL, 3, 0, '2026-10-04', 'BG05'),
('HA-2026-00564', 'HH-00103', '2026-10-09', 'HousingPlacement', 'APR', '2026-11-01', 4, 3550, '2026-10-02', 'BG08'),
('HA-2026-00565', 'HH-00215', '2026-10-10', 'HousingPlacement', 'URV', NULL, 4, 25250, '2026-10-08', 'BG01'),
('HA-2026-00566', 'HH-00076', '2026-10-12', 'HousingPlacement', 'URV', NULL, 3, NULL, NULL, 'BG03'),
('HA-2026-00567', 'HH-00163', '2026-10-13', 'HousingPlacement', 'URV', NULL, 2, 0, '2026-09-02', 'BG05'),
('HA-2026-00568', 'HH-00040', '2026-10-13', 'HomeRepair', 'APR', '2026-10-22', 3, 9250, '2026-10-01', 'BG05'),
('HA-2026-00569', 'HH-00202', '2026-10-14', 'HousingPlacement', 'URV', NULL, 4, 15000, '2026-09-12', 'BG04'),
('HA-2026-00570', 'HH-00231', '2026-10-16', 'HousingPlacement', 'REJ', '2026-10-29', 6, NULL, NULL, 'BG05'),
('HA-2026-00571', 'HH-00039', '2026-10-16', 'HousingPlacement', 'SUB', NULL, 7, 11500, '2026-10-13', 'BG02'),
('HA-2026-00572', 'HH-00198', '2026-10-17', 'HomeRepair', 'URV', NULL, 8, 16000, '2026-10-15', 'BG04'),
('HA-2026-00573', 'HH-00191', '2026-10-17', 'HousingPlacement', 'URV', NULL, 6, 11500, '2026-09-08', 'BG04'),
('HA-2026-00574', 'HH-00165', '2026-10-20', 'HomeRepair', 'APR', '2026-10-28', 1, 6500, '2026-09-11', 'BG06'),
('HA-2026-00575', 'HH-00064', '2026-10-21', 'HousingPlacement', 'WDR', NULL, 2, 17500, '2026-10-20', 'BG02'),
('HA-2026-00576', 'HH-00007', '2026-10-21', 'HousingPlacement', 'SUB', NULL, 5, 12000, '2026-10-07', 'BG01'),
('HA-2026-00577', 'HH-00047', '2026-10-25', 'HomeRepair', 'URV', NULL, 6, 6750, '2026-09-14', 'BG08'),
('HA-2026-00578', 'HH-00089', '2026-10-27', 'HousingPlacement', 'URV', NULL, 4, 4000, '2026-10-05', 'BG02'),
('HA-2026-00579', 'HH-00177', '2026-10-31', 'HousingPlacement', 'URV', NULL, 7, 15500, '2026-10-20', 'BG02');

INSERT INTO placementapps (app_no, fromaddr, needby) VALUES
('HA-2024-00002', '232 Santol Street', '2025-03-29'),
('HA-2024-00003', '124 Ilang-Ilang Lane', '2025-03-15'),
('HA-2024-00004', '174 Kalayaan Avenue', '2025-01-08'),
('HA-2024-00005', 'Purok 2, Kalayaan Avenue', '2025-01-01'),
('HA-2024-00006', 'Purok 4, Santol Street', '2025-01-25'),
('HA-2024-00007', 'Block 6 Lot 23, Kalayaan Avenue', '2025-03-26'),
('HA-2024-00009', '275 Sampaguita Lane', '2025-01-11'),
('HA-2024-00010', 'Purok 6, Acacia Street', '2025-02-15'),
('HA-2024-00011', 'Block 16 Lot 24, Sampaguita Lane', '2025-03-19'),
('HA-2024-00012', 'Block 2 Lot 1, Molave Road', '2025-01-25'),
('HA-2024-00015', 'Block 15 Lot 18, Kalayaan Avenue', '2025-03-01'),
('HA-2024-00017', 'Purok 2, Santol Street', '2025-04-21'),
('HA-2024-00018', 'Purok 4, Kalayaan Avenue', '2025-04-01'),
('HA-2024-00019', 'Purok 7, Santol Street', '2025-01-10'),
('HA-2024-00023', 'Block 2 Lot 1, Santol Street', '2025-03-17'),
('HA-2024-00025', 'Purok 3, Talisay Road', '2025-01-17'),
('HA-2024-00026', 'Block 8 Lot 12, Rosal Street', '2025-04-03'),
('HA-2024-00027', '177 Talisay Road', '2025-03-23'),
('HA-2024-00030', 'Purok 3, Rosal Street', '2025-02-13'),
('HA-2024-00031', 'Purok 3, Santol Street', '2025-01-15'),
('HA-2024-00032', 'Block 8 Lot 6, Kalayaan Avenue', '2025-02-22'),
('HA-2024-00033', '86 Rosal Street', '2025-02-10'),
('HA-2024-00034', '15 Mabini Street', '2025-01-13'),
('HA-2024-00038', 'Purok 1, Ilang-Ilang Lane', '2025-04-14'),
('HA-2024-00039', 'Purok 4, Santol Street', '2025-02-11'),
('HA-2024-00040', 'Block 4 Lot 11, Ilang-Ilang Lane', '2025-04-18'),
('HA-2024-00041', 'Purok 3, Molave Road', '2025-03-18'),
('HA-2024-00042', '29 Acacia Street', '2025-05-14'),
('HA-2024-00044', '174 Kalayaan Avenue', '2025-03-23'),
('HA-2024-00046', 'Purok 6, Rosal Street', '2025-04-25'),
('HA-2024-00047', 'Block 16 Lot 25, Ilang-Ilang Lane', '2025-04-14'),
('HA-2024-00049', '29 Mabini Street', '2025-05-25'),
('HA-2024-00052', '138 Talisay Road', '2025-05-16'),
('HA-2025-00053', 'Block 9 Lot 26, Mabini Street', '2025-03-28'),
('HA-2025-00056', '192 Molave Road', '2025-02-11'),
('HA-2025-00058', '29 Acacia Street', '2025-05-20'),
('HA-2025-00059', 'Purok 1, Mabini Street', '2025-04-17'),
('HA-2025-00062', '195 Rosal Street', '2025-06-09'),
('HA-2025-00063', 'Block 16 Lot 21, Rosal Street', '2025-03-06'),
('HA-2025-00064', 'Purok 7, Molave Road', '2025-06-12'),
('HA-2025-00065', 'Block 4 Lot 20, Santol Street', '2025-04-25'),
('HA-2025-00066', '23 Molave Road', '2025-05-22'),
('HA-2025-00067', '260 Narra Street', '2025-03-08'),
('HA-2025-00069', '186 Narra Street', '2025-03-03'),
('HA-2025-00070', '256 Sampaguita Lane', '2025-04-21'),
('HA-2025-00071', 'Purok 2, Molave Road', '2025-03-13'),
('HA-2025-00073', 'Purok 2, Santol Street', '2025-05-31'),
('HA-2025-00074', 'Block 7 Lot 3, Acacia Street', '2025-05-23'),
('HA-2025-00076', 'Purok 5, Acacia Street', '2025-05-09'),
('HA-2025-00077', 'Purok 7, Santol Street', '2025-04-06'),
('HA-2025-00078', 'Block 16 Lot 22, Rosal Street', '2025-06-13'),
('HA-2025-00081', 'Purok 1, Ilang-Ilang Lane', '2025-03-14'),
('HA-2025-00082', 'Purok 7, Kalayaan Avenue', '2025-04-16'),
('HA-2025-00083', '29 Mabini Street', '2025-05-10'),
('HA-2025-00085', 'Block 3 Lot 17, Ilang-Ilang Lane', '2025-06-16'),
('HA-2025-00086', 'Purok 6, Acacia Street', '2025-07-03'),
('HA-2025-00087', 'Purok 7, Talisay Road', '2025-04-02'),
('HA-2025-00088', 'Purok 3, Kalayaan Avenue', '2025-05-12'),
('HA-2025-00091', '30 Molave Road', '2025-04-02'),
('HA-2025-00092', '167 Rosal Street', '2025-05-30'),
('HA-2025-00093', '192 Molave Road', '2025-04-06'),
('HA-2025-00094', 'Block 8 Lot 12, Rosal Street', '2025-05-05'),
('HA-2025-00098', '277 Kalayaan Avenue', '2025-05-13'),
('HA-2025-00100', '250 Santol Street', '2025-05-10'),
('HA-2025-00101', 'Purok 2, Narra Street', '2025-05-09'),
('HA-2025-00102', 'Block 4 Lot 5, Talisay Road', '2025-07-23'),
('HA-2025-00105', 'Purok 2, Kalayaan Avenue', '2025-06-29'),
('HA-2025-00106', 'Block 4 Lot 7, Talisay Road', '2025-04-15'),
('HA-2025-00114', 'Block 6 Lot 23, Kalayaan Avenue', '2025-07-16'),
('HA-2025-00115', 'Block 15 Lot 23, Rosal Street', '2025-07-09'),
('HA-2025-00117', 'Purok 5, Mabini Street', '2025-04-26'),
('HA-2025-00118', 'Purok 6, Rosal Street', '2025-07-09'),
('HA-2025-00120', '157 Talisay Road', '2025-05-27'),
('HA-2025-00121', '195 Rosal Street', '2025-07-31'),
('HA-2025-00123', 'Purok 6, Santol Street', '2025-06-01'),
('HA-2025-00125', 'Block 4 Lot 7, Talisay Road', '2025-08-16'),
('HA-2025-00126', 'Block 1 Lot 3, Talisay Road', '2025-06-22'),
('HA-2025-00128', 'Purok 2, Ilang-Ilang Lane', '2025-07-05'),
('HA-2025-00129', '85 Kalayaan Avenue', '2025-08-19'),
('HA-2025-00132', 'Block 9 Lot 13, Ilang-Ilang Lane', '2025-08-09'),
('HA-2025-00136', 'Block 4 Lot 11, Ilang-Ilang Lane', '2025-06-07'),
('HA-2025-00138', 'Purok 5, Mabini Street', '2025-07-15'),
('HA-2025-00139', '277 Kalayaan Avenue', '2025-08-10'),
('HA-2025-00140', 'Block 16 Lot 23, Rosal Street', '2025-06-04'),
('HA-2025-00143', '119 Talisay Road', '2025-09-03'),
('HA-2025-00146', 'Block 16 Lot 23, Rosal Street', '2025-08-18'),
('HA-2025-00147', 'Block 8 Lot 10, Sampaguita Lane', '2025-09-11'),
('HA-2025-00148', '28 Molave Road', '2025-06-11'),
('HA-2025-00151', 'Purok 6, Mabini Street', '2025-07-24'),
('HA-2025-00153', '15 Mabini Street', '2025-09-10'),
('HA-2025-00162', 'Purok 6, Mabini Street', '2025-10-12'),
('HA-2025-00165', 'Purok 4, Narra Street', '2025-10-14'),
('HA-2025-00170', 'Purok 2, Rosal Street', '2025-08-18'),
('HA-2025-00171', 'Purok 3, Kalayaan Avenue', '2025-09-12'),
('HA-2025-00174', 'Purok 3, Ilang-Ilang Lane', '2025-08-19'),
('HA-2025-00175', 'Block 4 Lot 14, Acacia Street', '2025-10-27'),
('HA-2025-00177', 'Block 1 Lot 15, Rosal Street', '2025-09-30'),
('HA-2025-00184', 'Block 9 Lot 21, Mabini Street', '2025-08-29'),
('HA-2025-00185', 'Block 7 Lot 5, Kalayaan Avenue', '2025-08-24'),
('HA-2025-00186', 'Purok 1, Ilang-Ilang Lane', '2025-11-13');

INSERT INTO placementapps (app_no, fromaddr, needby) VALUES
('HA-2025-00187', 'Block 11 Lot 1, Kalayaan Avenue', '2025-11-11'),
('HA-2025-00188', '20 Rosal Street', '2025-09-06'),
('HA-2025-00190', 'Block 15 Lot 23, Rosal Street', '2025-08-08'),
('HA-2025-00192', 'Purok 3, Mabini Street', '2025-08-14'),
('HA-2025-00193', 'Purok 2, Santol Street', '2025-11-02'),
('HA-2025-00195', 'Block 4 Lot 20, Santol Street', '2025-09-12'),
('HA-2025-00196', 'Purok 5, Mabini Street', '2025-10-13'),
('HA-2025-00199', '286 Sampaguita Lane', '2025-09-28'),
('HA-2025-00201', 'Block 9 Lot 5, Molave Road', '2025-11-19'),
('HA-2025-00205', '77 Molave Road', '2025-10-31'),
('HA-2025-00206', '30 Molave Road', '2025-08-27'),
('HA-2025-00207', 'Purok 1, Santol Street', '2025-11-06'),
('HA-2025-00209', 'Purok 2, Narra Street', '2025-10-12'),
('HA-2025-00210', 'Block 2 Lot 7, Mabini Street', '2025-09-27'),
('HA-2025-00212', 'Block 2 Lot 15, Molave Road', '2025-10-24'),
('HA-2025-00213', 'Purok 1, Mabini Street', '2025-12-12'),
('HA-2025-00214', 'Block 13 Lot 11, Talisay Road', '2025-09-06'),
('HA-2025-00215', '250 Santol Street', '2025-08-22'),
('HA-2025-00216', '30 Molave Road', '2025-09-10'),
('HA-2025-00217', 'Purok 4, Kalayaan Avenue', '2025-08-28'),
('HA-2025-00218', 'Block 15 Lot 25, Talisay Road', '2025-11-19'),
('HA-2025-00219', 'Block 8 Lot 3, Kalayaan Avenue', '2025-09-29'),
('HA-2025-00221', 'Purok 4, Rosal Street', '2025-09-16'),
('HA-2025-00222', 'Block 14 Lot 19, Santol Street', '2025-09-20'),
('HA-2025-00223', 'Block 2 Lot 7, Mabini Street', '2025-09-14'),
('HA-2025-00225', 'Block 7 Lot 1, Narra Street', '2025-11-06'),
('HA-2025-00227', 'Block 4 Lot 14, Rosal Street', '2025-10-26'),
('HA-2025-00232', 'Block 1 Lot 6, Talisay Road', '2025-11-22'),
('HA-2025-00233', 'Block 16 Lot 21, Rosal Street', '2025-09-25'),
('HA-2025-00234', '195 Rosal Street', '2025-10-16'),
('HA-2025-00235', 'Block 6 Lot 24, Rosal Street', '2025-12-14'),
('HA-2025-00236', 'Block 9 Lot 21, Mabini Street', '2025-09-14'),
('HA-2025-00237', 'Block 4 Lot 20, Santol Street', '2025-12-15'),
('HA-2025-00239', 'Purok 1, Narra Street', '2025-11-28'),
('HA-2025-00241', 'Block 2 Lot 15, Molave Road', '2025-12-22'),
('HA-2025-00242', '72 Molave Road', '2025-12-08'),
('HA-2025-00247', 'Block 9 Lot 5, Molave Road', '2025-12-03'),
('HA-2025-00248', '167 Rosal Street', '2025-12-01'),
('HA-2025-00251', 'Block 2 Lot 19, Kalayaan Avenue', '2026-01-17'),
('HA-2025-00252', 'Block 4 Lot 14, Acacia Street', '2025-12-21'),
('HA-2025-00255', 'Block 6 Lot 27, Sampaguita Lane', '2025-12-04'),
('HA-2025-00257', '112 Molave Road', '2025-11-01'),
('HA-2025-00258', '112 Molave Road', '2026-01-21'),
('HA-2025-00259', 'Purok 4, Santol Street', '2026-01-25'),
('HA-2025-00260', '256 Sampaguita Lane', '2025-12-12'),
('HA-2025-00263', 'Block 9 Lot 5, Molave Road', '2026-01-28'),
('HA-2025-00264', 'Block 10 Lot 21, Acacia Street', '2025-10-13'),
('HA-2025-00267', 'Block 2 Lot 15, Ilang-Ilang Lane', '2025-12-30'),
('HA-2025-00270', 'Purok 3, Rosal Street', '2025-10-20'),
('HA-2025-00271', 'Block 9 Lot 13, Ilang-Ilang Lane', '2025-12-19'),
('HA-2025-00272', 'Block 7 Lot 3, Acacia Street', '2025-12-21'),
('HA-2025-00276', 'Purok 3, Ilang-Ilang Lane', '2026-02-01'),
('HA-2025-00279', '21 Molave Road', '2025-12-25'),
('HA-2025-00280', 'Block 16 Lot 22, Rosal Street', '2026-01-28'),
('HA-2025-00281', 'Purok 7, Narra Street', '2025-11-21'),
('HA-2025-00282', 'Block 5 Lot 18, Kalayaan Avenue', '2025-10-21'),
('HA-2025-00283', '101 Mabini Street', '2025-10-23'),
('HA-2025-00284', '254 Molave Road', '2026-01-11'),
('HA-2025-00288', 'Purok 7, Narra Street', '2025-12-01'),
('HA-2025-00289', '114 Ilang-Ilang Lane', '2025-12-31'),
('HA-2025-00290', 'Purok 4, Santol Street', '2026-01-17'),
('HA-2025-00294', 'Block 13 Lot 24, Acacia Street', '2026-01-27'),
('HA-2025-00296', 'Block 8 Lot 12, Rosal Street', '2025-11-20'),
('HA-2025-00298', 'Purok 2, Molave Road', '2026-02-12'),
('HA-2025-00300', 'Block 7 Lot 10, Mabini Street', '2026-01-29'),
('HA-2025-00301', 'Block 2 Lot 7, Mabini Street', '2026-02-13'),
('HA-2025-00302', 'Block 8 Lot 6, Kalayaan Avenue', '2025-12-04'),
('HA-2025-00303', '81 Ilang-Ilang Lane', '2026-02-10'),
('HA-2025-00307', 'Block 9 Lot 26, Mabini Street', '2025-12-05'),
('HA-2025-00310', 'Purok 2, Santol Street', '2026-01-14'),
('HA-2025-00311', 'Purok 7, Santol Street', '2026-01-07'),
('HA-2025-00313', 'Block 4 Lot 20, Santol Street', '2026-03-29'),
('HA-2025-00314', 'Block 2 Lot 15, Ilang-Ilang Lane', '2026-03-24'),
('HA-2025-00316', 'Purok 2, Santol Street', '2026-02-24'),
('HA-2025-00318', 'Purok 5, Acacia Street', '2026-02-12'),
('HA-2025-00319', '213 Mabini Street', '2026-03-14'),
('HA-2025-00321', '195 Rosal Street', '2026-04-09'),
('HA-2025-00324', 'Block 10 Lot 28, Ilang-Ilang Lane', '2026-04-10'),
('HA-2025-00326', 'Block 11 Lot 13, Mabini Street', '2026-03-19'),
('HA-2025-00327', 'Block 1 Lot 6, Talisay Road', '2026-02-28'),
('HA-2025-00328', 'Block 1 Lot 15, Rosal Street', '2026-01-31'),
('HA-2025-00329', '277 Kalayaan Avenue', '2026-01-19'),
('HA-2025-00332', 'Block 12 Lot 4, Rosal Street', '2026-01-26'),
('HA-2025-00333', 'Block 15 Lot 25, Talisay Road', '2026-02-15'),
('HA-2025-00335', 'Block 8 Lot 22, Talisay Road', '2026-03-17'),
('HA-2025-00337', 'Purok 7, Talisay Road', '2026-03-01'),
('HA-2025-00338', 'Block 6 Lot 27, Sampaguita Lane', '2026-03-07'),
('HA-2025-00339', 'Block 11 Lot 13, Mabini Street', '2026-02-26'),
('HA-2025-00340', 'Block 9 Lot 26, Mabini Street', '2026-01-22'),
('HA-2025-00342', 'Block 15 Lot 25, Talisay Road', '2026-03-18'),
('HA-2025-00343', 'Block 7 Lot 3, Acacia Street', '2026-03-29'),
('HA-2025-00346', 'Purok 5, Narra Street', '2026-02-23'),
('HA-2025-00347', '86 Rosal Street', '2026-02-05'),
('HA-2025-00348', 'Block 11 Lot 16, Ilang-Ilang Lane', '2026-04-08'),
('HA-2025-00349', 'Purok 6, Talisay Road', '2026-04-15'),
('HA-2026-00351', '29 Acacia Street', '2026-02-23'),
('HA-2026-00352', '210 Sampaguita Lane', '2026-03-04'),
('HA-2026-00354', 'Purok 3, Santol Street', '2026-03-05'),
('HA-2026-00355', 'Purok 5, Narra Street', '2026-04-10'),
('HA-2026-00356', 'Block 2 Lot 15, Molave Road', '2026-04-24');

INSERT INTO placementapps (app_no, fromaddr, needby) VALUES
('HA-2026-00358', 'Block 16 Lot 13, Narra Street', '2026-02-24'),
('HA-2026-00360', 'Purok 5, Ilang-Ilang Lane', '2026-05-03'),
('HA-2026-00366', 'Purok 6, Santol Street', '2026-03-14'),
('HA-2026-00367', '191 Rosal Street', '2026-04-26'),
('HA-2026-00368', 'Block 6 Lot 16, Ilang-Ilang Lane', '2026-03-31'),
('HA-2026-00369', 'Block 5 Lot 18, Kalayaan Avenue', '2026-05-07'),
('HA-2026-00370', '81 Ilang-Ilang Lane', '2026-03-26'),
('HA-2026-00371', 'Block 16 Lot 9, Sampaguita Lane', '2026-05-29'),
('HA-2026-00372', 'Block 7 Lot 26, Ilang-Ilang Lane', '2026-04-04'),
('HA-2026-00373', 'Block 3 Lot 16, Talisay Road', '2026-05-09'),
('HA-2026-00375', 'Block 3 Lot 16, Talisay Road', '2026-06-01'),
('HA-2026-00377', '12 Sampaguita Lane', '2026-03-29'),
('HA-2026-00379', 'Block 10 Lot 21, Acacia Street', '2026-04-25'),
('HA-2026-00380', 'Block 9 Lot 6, Sampaguita Lane', '2026-06-16'),
('HA-2026-00381', 'Block 6 Lot 24, Rosal Street', '2026-05-04'),
('HA-2026-00382', 'Purok 1, Ilang-Ilang Lane', '2026-04-02'),
('HA-2026-00383', 'Block 12 Lot 23, Kalayaan Avenue', '2026-04-08'),
('HA-2026-00385', '29 Mabini Street', '2026-04-20'),
('HA-2026-00386', 'Block 7 Lot 26, Ilang-Ilang Lane', '2026-03-28'),
('HA-2026-00388', '165 Molave Road', '2026-04-05'),
('HA-2026-00391', 'Purok 4, Rosal Street', '2026-04-27'),
('HA-2026-00392', '77 Sampaguita Lane', '2026-07-03'),
('HA-2026-00395', 'Block 4 Lot 24, Ilang-Ilang Lane', '2026-07-13'),
('HA-2026-00396', 'Block 1 Lot 13, Kalayaan Avenue', '2026-05-19'),
('HA-2026-00399', '144 Rosal Street', '2026-04-11'),
('HA-2026-00401', 'Purok 3, Narra Street', '2026-05-31'),
('HA-2026-00402', 'Purok 1, Talisay Road', '2026-04-18'),
('HA-2026-00403', '111 Kalayaan Avenue', '2026-07-13'),
('HA-2026-00405', '111 Kalayaan Avenue', '2026-06-28'),
('HA-2026-00407', 'Block 16 Lot 22, Rosal Street', '2026-05-20'),
('HA-2026-00409', 'Purok 3, Ilang-Ilang Lane', '2026-08-07'),
('HA-2026-00410', 'Block 9 Lot 6, Narra Street', '2026-07-28'),
('HA-2026-00413', '202 Kalayaan Avenue', '2026-08-19'),
('HA-2026-00414', 'Purok 3, Narra Street', '2026-06-21'),
('HA-2026-00416', '108 Mabini Street', '2026-06-26'),
('HA-2026-00418', 'Block 4 Lot 14, Rosal Street', '2026-05-26'),
('HA-2026-00419', 'Block 15 Lot 23, Rosal Street', '2026-07-07'),
('HA-2026-00420', '275 Sampaguita Lane', '2026-06-04'),
('HA-2026-00423', '46 Acacia Street', '2026-06-08'),
('HA-2026-00424', 'Block 4 Lot 20, Santol Street', '2026-07-11'),
('HA-2026-00426', 'Purok 3, Molave Road', '2026-07-07'),
('HA-2026-00427', '213 Mabini Street', '2026-08-15'),
('HA-2026-00428', 'Block 7 Lot 3, Acacia Street', '2026-05-16'),
('HA-2026-00429', 'Purok 7, Molave Road', '2026-08-31'),
('HA-2026-00431', 'Purok 4, Santol Street', '2026-06-30'),
('HA-2026-00432', 'Purok 4, Rosal Street', '2026-08-22'),
('HA-2026-00433', 'Purok 7, Kalayaan Avenue', '2026-09-06'),
('HA-2026-00436', 'Block 10 Lot 28, Ilang-Ilang Lane', '2026-07-25'),
('HA-2026-00439', '77 Molave Road', '2026-06-19'),
('HA-2026-00440', 'Purok 1, Santol Street', '2026-07-22'),
('HA-2026-00441', 'Block 13 Lot 11, Talisay Road', '2026-07-04'),
('HA-2026-00442', 'Block 16 Lot 21, Rosal Street', '2026-07-17'),
('HA-2026-00443', 'Purok 4, Kalayaan Avenue', '2026-07-11'),
('HA-2026-00444', 'Purok 1, Talisay Road', '2026-10-04'),
('HA-2026-00445', '232 Ilang-Ilang Lane', '2026-08-19'),
('HA-2026-00447', 'Purok 3, Santol Street', '2026-07-09'),
('HA-2026-00449', 'Block 6 Lot 7, Santol Street', '2026-10-03'),
('HA-2026-00450', 'Block 2 Lot 17, Ilang-Ilang Lane', '2026-09-02'),
('HA-2026-00457', '286 Sampaguita Lane', '2026-08-02'),
('HA-2026-00459', '250 Santol Street', '2026-08-06'),
('HA-2026-00460', 'Purok 2, Santol Street', '2026-09-18'),
('HA-2026-00461', 'Block 7 Lot 11, Acacia Street', '2026-10-08'),
('HA-2026-00462', 'Block 3 Lot 18, Santol Street', '2026-11-03'),
('HA-2026-00463', 'Block 2 Lot 1, Santol Street', '2026-08-10'),
('HA-2026-00464', 'Block 5 Lot 9, Santol Street', '2026-07-09'),
('HA-2026-00465', 'Purok 5, Santol Street', '2026-11-06'),
('HA-2026-00468', 'Block 10 Lot 9, Kalayaan Avenue', '2026-09-08'),
('HA-2026-00469', 'Block 4 Lot 20, Santol Street', '2026-07-30'),
('HA-2026-00470', '174 Kalayaan Avenue', '2026-08-09'),
('HA-2026-00474', 'Block 16 Lot 6, Mabini Street', '2026-11-06'),
('HA-2026-00475', 'Purok 1, Talisay Road', '2026-09-07'),
('HA-2026-00476', 'Purok 3, Kalayaan Avenue', '2026-09-18'),
('HA-2026-00477', 'Block 10 Lot 16, Mabini Street', '2026-10-14'),
('HA-2026-00478', 'Purok 2, Rosal Street', '2026-11-14'),
('HA-2026-00479', '119 Talisay Road', '2026-10-25'),
('HA-2026-00480', 'Purok 3, Mabini Street', '2026-08-13'),
('HA-2026-00481', 'Purok 7, Kalayaan Avenue', '2026-10-19'),
('HA-2026-00483', '118 Rosal Street', '2026-08-31'),
('HA-2026-00484', 'Block 4 Lot 4, Santol Street', '2026-09-18'),
('HA-2026-00487', 'Purok 4, Santol Street', '2026-09-24'),
('HA-2026-00488', 'Purok 6, Mabini Street', '2026-11-28'),
('HA-2026-00489', '186 Narra Street', '2026-11-26'),
('HA-2026-00490', '118 Rosal Street', '2026-12-08'),
('HA-2026-00491', 'Purok 1, Ilang-Ilang Lane', '2026-11-29'),
('HA-2026-00492', 'Block 2 Lot 15, Molave Road', '2026-11-14'),
('HA-2026-00494', 'Block 6 Lot 16, Ilang-Ilang Lane', '2026-10-31'),
('HA-2026-00495', '77 Molave Road', '2026-09-10'),
('HA-2026-00498', '81 Ilang-Ilang Lane', '2026-12-20'),
('HA-2026-00500', 'Block 10 Lot 16, Mabini Street', '2026-09-03'),
('HA-2026-00501', 'Purok 5, Kalayaan Avenue', '2026-10-02'),
('HA-2026-00502', 'Purok 3, Molave Road', '2026-12-02'),
('HA-2026-00503', 'Block 4 Lot 24, Ilang-Ilang Lane', '2026-10-25'),
('HA-2026-00504', 'Purok 1, Talisay Road', '2026-12-03'),
('HA-2026-00505', '226 Mabini Street', '2026-10-03'),
('HA-2026-00506', 'Purok 3, Ilang-Ilang Lane', '2026-09-28'),
('HA-2026-00507', 'Block 7 Lot 10, Mabini Street', '2026-11-23'),
('HA-2026-00508', 'Purok 3, Santol Street', '2026-09-25'),
('HA-2026-00509', 'Purok 2, Narra Street', '2026-09-22'),
('HA-2026-00510', '242 Santol Street', '2026-09-08'),
('HA-2026-00511', 'Block 9 Lot 17, Kalayaan Avenue', '2026-12-07');

INSERT INTO placementapps (app_no, fromaddr, needby) VALUES
('HA-2026-00513', 'Block 8 Lot 2, Santol Street', '2026-10-16'),
('HA-2026-00514', '191 Rosal Street', '2026-09-10'),
('HA-2026-00515', 'Purok 6, Talisay Road', '2026-10-11'),
('HA-2026-00516', 'Block 9 Lot 21, Mabini Street', '2026-12-18'),
('HA-2026-00520', 'Purok 6, Kalayaan Avenue', '2026-10-09'),
('HA-2026-00521', 'Purok 1, Narra Street', '2026-12-05'),
('HA-2026-00523', 'Block 16 Lot 23, Rosal Street', '2026-09-26'),
('HA-2026-00524', '15 Talisay Road', '2027-01-01'),
('HA-2026-00525', 'Block 10 Lot 9, Kalayaan Avenue', '2026-12-23'),
('HA-2026-00526', 'Block 4 Lot 14, Acacia Street', '2026-10-11'),
('HA-2026-00530', 'Block 15 Lot 25, Talisay Road', '2026-12-06'),
('HA-2026-00531', '265 Rosal Street', '2026-10-08'),
('HA-2026-00534', '265 Rosal Street', '2027-01-17'),
('HA-2026-00536', 'Purok 7, Santol Street', '2026-12-13'),
('HA-2026-00538', 'Purok 6, Narra Street', '2026-12-02'),
('HA-2026-00539', '277 Kalayaan Avenue', '2026-12-06'),
('HA-2026-00540', 'Purok 1, Talisay Road', '2027-01-27'),
('HA-2026-00541', 'Purok 3, Santol Street', '2026-12-07'),
('HA-2026-00547', '214 Acacia Street', '2026-10-22'),
('HA-2026-00548', 'Block 4 Lot 14, Rosal Street', '2026-12-01'),
('HA-2026-00551', '15 Talisay Road', '2026-10-29'),
('HA-2026-00552', 'Block 9 Lot 13, Kalayaan Avenue', '2027-02-07'),
('HA-2026-00553', 'Block 8 Lot 4, Sampaguita Lane', '2027-01-31'),
('HA-2026-00554', 'Purok 4, Rosal Street', '2026-10-31'),
('HA-2026-00557', '37 Molave Road', '2027-01-20'),
('HA-2026-00558', 'Block 7 Lot 26, Acacia Street', '2026-10-30'),
('HA-2026-00561', 'Block 11 Lot 13, Mabini Street', '2027-01-19'),
('HA-2026-00563', 'Purok 4, Talisay Road', '2026-11-17'),
('HA-2026-00564', 'Purok 1, Ilang-Ilang Lane', '2027-02-27'),
('HA-2026-00565', 'Block 2 Lot 1, Molave Road', '2027-02-23'),
('HA-2026-00566', 'Purok 3, Talisay Road', '2027-01-19'),
('HA-2026-00567', 'Block 4 Lot 5, Talisay Road', '2027-02-16'),
('HA-2026-00569', '191 Rosal Street', '2026-12-21'),
('HA-2026-00570', 'Block 9 Lot 13, Ilang-Ilang Lane', '2027-01-06'),
('HA-2026-00571', 'Block 2 Lot 19, Kalayaan Avenue', '2026-12-03'),
('HA-2026-00573', 'Block 2 Lot 1, Santol Street', '2027-03-16'),
('HA-2026-00575', 'Purok 6, Ilang-Ilang Lane', '2027-01-01'),
('HA-2026-00576', '77 Sampaguita Lane', '2026-12-15'),
('HA-2026-00578', 'Purok 6, Santol Street', '2027-03-20'),
('HA-2026-00579', 'Block 7 Lot 10, Mabini Street', '2027-01-27');

INSERT INTO repairapps (app_no, propref, workdesc) VALUES
('HA-2024-00001', 'DW-00135-A', 'Replace weather-damaged door and window frames.'),
('HA-2024-00008', 'DW-00102-A', 'Repair the leaking roof and damaged ceiling in the main room.'),
('HA-2024-00013', 'DW-00226-A', 'Repair the kitchen roof and rainwater drainage connection.'),
('HA-2024-00014', 'DW-00030-A', 'Repair damaged roof covering above the sleeping area.'),
('HA-2024-00016', 'DW-00216-B', 'Restore the damaged floor section and secure loose wall boards.'),
('HA-2024-00020', 'DW-00213-A', 'Repair the kitchen roof and rainwater drainage connection.'),
('HA-2024-00021', 'DW-00202-B', 'Replace weather-damaged door and window frames.'),
('HA-2024-00022', 'DW-00215-A', 'Restore the wash area flooring and damaged wall finish.'),
('HA-2024-00024', 'DW-00118-A', 'Repair the kitchen roof and rainwater drainage connection.'),
('HA-2024-00028', 'DW-00027-A', 'Replace weather-damaged door and window frames.'),
('HA-2024-00029', 'DW-00068-B', 'Repair damaged roof covering above the sleeping area.'),
('HA-2024-00035', 'DW-00064-B', 'Replace deteriorated wall panels and restore the affected partition.'),
('HA-2024-00036', 'DW-00092-A', 'Repair the leaking roof and damaged ceiling in the main room.'),
('HA-2024-00037', 'DW-00201-B', 'Restore the wash area flooring and damaged wall finish.'),
('HA-2024-00043', 'DW-00128-B', 'Repair the kitchen roof and rainwater drainage connection.'),
('HA-2024-00045', 'DW-00159-B', 'Repair the leaking roof and damaged ceiling in the main room.'),
('HA-2024-00048', 'DW-00148-A', 'Restore the damaged floor section and secure loose wall boards.'),
('HA-2024-00050', 'DW-00186-A', 'Repair the leaking roof and damaged ceiling in the main room.'),
('HA-2024-00051', 'DW-00066-A', 'Repair the kitchen roof and rainwater drainage connection.'),
('HA-2025-00054', 'DW-00034-B', 'Repair damaged roof covering above the sleeping area.'),
('HA-2025-00055', 'DW-00086-A', 'Replace weather-damaged door and window frames.'),
('HA-2025-00057', 'DW-00121-A', 'Restore the wash area flooring and damaged wall finish.'),
('HA-2025-00060', 'DW-00196-A', 'Repair the leaking roof and damaged ceiling in the main room.'),
('HA-2025-00061', 'DW-00013-A', 'Replace deteriorated wall panels and restore the affected partition.'),
('HA-2025-00068', 'DW-00094-B', 'Restore the wash area flooring and damaged wall finish.'),
('HA-2025-00072', 'DW-00161-B', 'Repair damaged roof covering above the sleeping area.'),
('HA-2025-00075', 'DW-00167-A', 'Replace weather-damaged door and window frames.'),
('HA-2025-00079', 'DW-00141-A', 'Repair the kitchen roof and rainwater drainage connection.'),
('HA-2025-00080', 'DW-00158-A', 'Replace deteriorated wall panels and restore the affected partition.'),
('HA-2025-00084', 'DW-00008-A', 'Repair damaged roof covering above the sleeping area.'),
('HA-2025-00089', 'DW-00181-A', 'Repair the main-room ceiling and supporting nonstructural finish.'),
('HA-2025-00090', 'DW-00203-B', 'Replace deteriorated wall panels and restore the affected partition.'),
('HA-2025-00095', 'DW-00212-A', 'Repair the leaking roof and damaged ceiling in the main room.'),
('HA-2025-00096', 'DW-00073-B', 'Repair the kitchen roof and rainwater drainage connection.'),
('HA-2025-00097', 'DW-00218-A', 'Restore the wash area flooring and damaged wall finish.'),
('HA-2025-00099', 'DW-00120-A', 'Repair the main-room ceiling and supporting nonstructural finish.'),
('HA-2025-00103', 'DW-00105-A', 'Repair the kitchen roof and rainwater drainage connection.'),
('HA-2025-00104', 'DW-00231-A', 'Restore the wash area flooring and damaged wall finish.'),
('HA-2025-00107', 'DW-00190-A', 'Repair the main-room ceiling and supporting nonstructural finish.'),
('HA-2025-00108', 'DW-00124-A', 'Replace deteriorated wall panels and restore the affected partition.'),
('HA-2025-00109', 'DW-00038-B', 'Repair the kitchen roof and rainwater drainage connection.'),
('HA-2025-00110', 'DW-00008-A', 'Restore the damaged floor section and secure loose wall boards.'),
('HA-2025-00111', 'DW-00120-A', 'Repair the kitchen roof and rainwater drainage connection.'),
('HA-2025-00112', 'DW-00087-A', 'Replace deteriorated wall panels and restore the affected partition.'),
('HA-2025-00113', 'DW-00008-A', 'Replace weather-damaged door and window frames.'),
('HA-2025-00116', 'DW-00157-A', 'Replace deteriorated wall panels and restore the affected partition.'),
('HA-2025-00119', 'DW-00012-B', 'Repair the leaking roof and damaged ceiling in the main room.'),
('HA-2025-00122', 'DW-00086-A', 'Replace weather-damaged door and window frames.'),
('HA-2025-00124', 'DW-00128-A', 'Repair the leaking roof and damaged ceiling in the main room.'),
('HA-2025-00127', 'DW-00144-A', 'Repair the kitchen roof and rainwater drainage connection.'),
('HA-2025-00130', 'DW-00125-A', 'Repair the kitchen roof and rainwater drainage connection.'),
('HA-2025-00131', 'DW-00030-A', 'Repair the main-room ceiling and supporting nonstructural finish.'),
('HA-2025-00133', 'DW-00068-B', 'Repair damaged roof covering above the sleeping area.'),
('HA-2025-00134', 'DW-00017-B', 'Replace deteriorated wall panels and restore the affected partition.'),
('HA-2025-00135', 'DW-00058-A', 'Repair the leaking roof and damaged ceiling in the main room.'),
('HA-2025-00137', 'DW-00076-B', 'Restore the wash area flooring and damaged wall finish.'),
('HA-2025-00141', 'DW-00101-A', 'Repair damaged roof covering above the sleeping area.'),
('HA-2025-00142', 'DW-00109-A', 'Restore the damaged floor section and secure loose wall boards.'),
('HA-2025-00144', 'DW-00143-B', 'Repair the main-room ceiling and supporting nonstructural finish.'),
('HA-2025-00145', 'DW-00034-A', 'Restore the wash area flooring and damaged wall finish.'),
('HA-2025-00149', 'DW-00229-A', 'Restore the wash area flooring and damaged wall finish.'),
('HA-2025-00150', 'DW-00147-A', 'Repair damaged roof covering above the sleeping area.'),
('HA-2025-00152', 'DW-00178-A', 'Repair the leaking roof and damaged ceiling in the main room.'),
('HA-2025-00154', 'DW-00160-B', 'Replace weather-damaged door and window frames.'),
('HA-2025-00155', 'DW-00026-B', 'Repair the leaking roof and damaged ceiling in the main room.'),
('HA-2025-00156', 'DW-00130-B', 'Restore the damaged floor section and secure loose wall boards.'),
('HA-2025-00157', 'DW-00156-A', 'Restore the damaged floor section and secure loose wall boards.'),
('HA-2025-00158', 'DW-00079-A', 'Repair damaged roof covering above the sleeping area.'),
('HA-2025-00159', 'DW-00208-A', 'Repair the leaking roof and damaged ceiling in the main room.'),
('HA-2025-00160', 'DW-00031-A', 'Repair the leaking roof and damaged ceiling in the main room.'),
('HA-2025-00161', 'DW-00221-B', 'Replace weather-damaged door and window frames.'),
('HA-2025-00163', 'DW-00064-A', 'Repair the main-room ceiling and supporting nonstructural finish.'),
('HA-2025-00164', 'DW-00198-A', 'Repair the kitchen roof and rainwater drainage connection.'),
('HA-2025-00166', 'DW-00056-A', 'Restore the damaged floor section and secure loose wall boards.'),
('HA-2025-00167', 'DW-00156-A', 'Restore the wash area flooring and damaged wall finish.'),
('HA-2025-00168', 'DW-00035-A', 'Replace deteriorated wall panels and restore the affected partition.'),
('HA-2025-00169', 'DW-00220-B', 'Repair the leaking roof and damaged ceiling in the main room.'),
('HA-2025-00172', 'DW-00217-A', 'Replace deteriorated wall panels and restore the affected partition.'),
('HA-2025-00173', 'DW-00059-A', 'Repair the kitchen roof and rainwater drainage connection.'),
('HA-2025-00176', 'DW-00073-A', 'Restore the wash area flooring and damaged wall finish.'),
('HA-2025-00178', 'DW-00122-A', 'Repair the kitchen roof and rainwater drainage connection.'),
('HA-2025-00179', 'DW-00045-A', 'Restore the wash area flooring and damaged wall finish.'),
('HA-2025-00180', 'DW-00100-A', 'Repair the main-room ceiling and supporting nonstructural finish.'),
('HA-2025-00181', 'DW-00212-A', 'Replace weather-damaged door and window frames.'),
('HA-2025-00182', 'DW-00022-A', 'Replace deteriorated wall panels and restore the affected partition.'),
('HA-2025-00183', 'DW-00200-B', 'Replace deteriorated wall panels and restore the affected partition.'),
('HA-2025-00189', 'DW-00233-B', 'Restore the damaged floor section and secure loose wall boards.'),
('HA-2025-00191', 'DW-00110-A', 'Replace deteriorated wall panels and restore the affected partition.'),
('HA-2025-00194', 'DW-00068-A', 'Restore the damaged floor section and secure loose wall boards.'),
('HA-2025-00197', 'DW-00225-A', 'Repair the main-room ceiling and supporting nonstructural finish.'),
('HA-2025-00198', 'DW-00228-A', 'Repair the main-room ceiling and supporting nonstructural finish.'),
('HA-2025-00200', 'DW-00099-A', 'Repair damaged roof covering above the sleeping area.'),
('HA-2025-00202', 'DW-00013-A', 'Restore the wash area flooring and damaged wall finish.'),
('HA-2025-00203', 'DW-00001-A', 'Replace deteriorated wall panels and restore the affected partition.'),
('HA-2025-00204', 'DW-00093-A', 'Repair the main-room ceiling and supporting nonstructural finish.'),
('HA-2025-00208', 'DW-00094-A', 'Repair the main-room ceiling and supporting nonstructural finish.'),
('HA-2025-00211', 'DW-00080-B', 'Restore the damaged floor section and secure loose wall boards.'),
('HA-2025-00220', 'DW-00033-B', 'Replace deteriorated wall panels and restore the affected partition.'),
('HA-2025-00224', 'DW-00162-A', 'Replace deteriorated wall panels and restore the affected partition.'),
('HA-2025-00226', 'DW-00053-A', 'Repair the kitchen roof and rainwater drainage connection.');

INSERT INTO repairapps (app_no, propref, workdesc) VALUES
('HA-2025-00228', 'DW-00057-A', 'Restore the wash area flooring and damaged wall finish.'),
('HA-2025-00229', 'DW-00014-A', 'Restore the wash area flooring and damaged wall finish.'),
('HA-2025-00230', 'DW-00049-A', 'Repair the leaking roof and damaged ceiling in the main room.'),
('HA-2025-00231', 'DW-00046-B', 'Repair the leaking roof and damaged ceiling in the main room.'),
('HA-2025-00238', 'DW-00140-A', 'Replace deteriorated wall panels and restore the affected partition.'),
('HA-2025-00240', 'DW-00142-A', 'Restore the wash area flooring and damaged wall finish.'),
('HA-2025-00243', 'DW-00115-A', 'Repair the kitchen roof and rainwater drainage connection.'),
('HA-2025-00244', 'DW-00027-A', 'Replace weather-damaged door and window frames.'),
('HA-2025-00245', 'DW-00044-A', 'Restore the wash area flooring and damaged wall finish.'),
('HA-2025-00246', 'DW-00167-A', 'Repair damaged roof covering above the sleeping area.'),
('HA-2025-00249', 'DW-00097-A', 'Repair the kitchen roof and rainwater drainage connection.'),
('HA-2025-00250', 'DW-00032-A', 'Repair the kitchen roof and rainwater drainage connection.'),
('HA-2025-00253', 'DW-00229-B', 'Replace weather-damaged door and window frames.'),
('HA-2025-00254', 'DW-00110-B', 'Replace weather-damaged door and window frames.'),
('HA-2025-00256', 'DW-00085-A', 'Repair the main-room ceiling and supporting nonstructural finish.'),
('HA-2025-00261', 'DW-00199-A', 'Restore the damaged floor section and secure loose wall boards.'),
('HA-2025-00262', 'DW-00183-A', 'Replace deteriorated wall panels and restore the affected partition.'),
('HA-2025-00265', 'DW-00214-A', 'Replace deteriorated wall panels and restore the affected partition.'),
('HA-2025-00266', 'DW-00034-A', 'Repair the main-room ceiling and supporting nonstructural finish.'),
('HA-2025-00268', 'DW-00178-A', 'Repair the kitchen roof and rainwater drainage connection.'),
('HA-2025-00269', 'DW-00160-A', 'Repair the main-room ceiling and supporting nonstructural finish.'),
('HA-2025-00273', 'DW-00077-B', 'Repair damaged roof covering above the sleeping area.'),
('HA-2025-00274', 'DW-00030-A', 'Replace weather-damaged door and window frames.'),
('HA-2025-00275', 'DW-00003-A', 'Repair the leaking roof and damaged ceiling in the main room.'),
('HA-2025-00277', 'DW-00104-A', 'Restore the wash area flooring and damaged wall finish.'),
('HA-2025-00278', 'DW-00037-A', 'Repair damaged roof covering above the sleeping area.'),
('HA-2025-00285', 'DW-00170-A', 'Restore the wash area flooring and damaged wall finish.'),
('HA-2025-00286', 'DW-00154-A', 'Restore the wash area flooring and damaged wall finish.'),
('HA-2025-00287', 'DW-00088-B', 'Repair damaged roof covering above the sleeping area.'),
('HA-2025-00291', 'DW-00112-A', 'Repair the main-room ceiling and supporting nonstructural finish.'),
('HA-2025-00292', 'DW-00141-A', 'Restore the damaged floor section and secure loose wall boards.'),
('HA-2025-00293', 'DW-00235-B', 'Repair damaged roof covering above the sleeping area.'),
('HA-2025-00295', 'DW-00169-B', 'Repair damaged roof covering above the sleeping area.'),
('HA-2025-00297', 'DW-00105-A', 'Restore the wash area flooring and damaged wall finish.'),
('HA-2025-00299', 'DW-00188-A', 'Repair the main-room ceiling and supporting nonstructural finish.'),
('HA-2025-00304', 'DW-00094-A', 'Restore the wash area flooring and damaged wall finish.'),
('HA-2025-00305', 'DW-00213-A', 'Replace deteriorated wall panels and restore the affected partition.'),
('HA-2025-00306', 'DW-00164-A', 'Repair the leaking roof and damaged ceiling in the main room.'),
('HA-2025-00308', 'DW-00087-A', 'Repair the kitchen roof and rainwater drainage connection.'),
('HA-2025-00309', 'DW-00011-A', 'Repair the main-room ceiling and supporting nonstructural finish.'),
('HA-2025-00312', 'DW-00145-A', 'Restore the wash area flooring and damaged wall finish.'),
('HA-2025-00315', 'DW-00203-A', 'Repair the leaking roof and damaged ceiling in the main room.'),
('HA-2025-00317', 'DW-00004-A', 'Repair the leaking roof and damaged ceiling in the main room.'),
('HA-2025-00320', 'DW-00022-A', 'Repair the leaking roof and damaged ceiling in the main room.'),
('HA-2025-00322', 'DW-00059-A', 'Repair the leaking roof and damaged ceiling in the main room.'),
('HA-2025-00323', 'DW-00120-A', 'Replace weather-damaged door and window frames.'),
('HA-2025-00325', 'DW-00006-A', 'Repair the kitchen roof and rainwater drainage connection.'),
('HA-2025-00330', 'DW-00148-A', 'Repair the leaking roof and damaged ceiling in the main room.'),
('HA-2025-00331', 'DW-00226-A', 'Repair the kitchen roof and rainwater drainage connection.'),
('HA-2025-00334', 'DW-00165-A', 'Repair the kitchen roof and rainwater drainage connection.'),
('HA-2025-00336', 'DW-00117-B', 'Replace weather-damaged door and window frames.'),
('HA-2025-00341', 'DW-00008-A', 'Replace deteriorated wall panels and restore the affected partition.'),
('HA-2025-00344', 'DW-00162-A', 'Repair the kitchen roof and rainwater drainage connection.'),
('HA-2025-00345', 'DW-00202-A', 'Replace deteriorated wall panels and restore the affected partition.'),
('HA-2025-00350', 'DW-00235-A', 'Repair the leaking roof and damaged ceiling in the main room.'),
('HA-2026-00353', 'DW-00087-B', 'Repair damaged roof covering above the sleeping area.'),
('HA-2026-00357', 'DW-00125-B', 'Replace weather-damaged door and window frames.'),
('HA-2026-00359', 'DW-00047-A', 'Replace deteriorated wall panels and restore the affected partition.'),
('HA-2026-00361', 'DW-00029-B', 'Restore the wash area flooring and damaged wall finish.'),
('HA-2026-00362', 'DW-00060-B', 'Repair damaged roof covering above the sleeping area.'),
('HA-2026-00363', 'DW-00122-A', 'Restore the wash area flooring and damaged wall finish.'),
('HA-2026-00364', 'DW-00063-A', 'Restore the damaged floor section and secure loose wall boards.'),
('HA-2026-00365', 'DW-00196-A', 'Restore the wash area flooring and damaged wall finish.'),
('HA-2026-00374', 'DW-00020-A', 'Replace weather-damaged door and window frames.'),
('HA-2026-00376', 'DW-00209-A', 'Repair the leaking roof and damaged ceiling in the main room.'),
('HA-2026-00378', 'DW-00147-A', 'Replace deteriorated wall panels and restore the affected partition.'),
('HA-2026-00384', 'DW-00025-A', 'Repair the kitchen roof and rainwater drainage connection.'),
('HA-2026-00387', 'DW-00202-A', 'Repair the main-room ceiling and supporting nonstructural finish.'),
('HA-2026-00389', 'DW-00135-B', 'Replace deteriorated wall panels and restore the affected partition.'),
('HA-2026-00390', 'DW-00010-A', 'Restore the wash area flooring and damaged wall finish.'),
('HA-2026-00393', 'DW-00170-B', 'Replace deteriorated wall panels and restore the affected partition.'),
('HA-2026-00394', 'DW-00212-A', 'Repair the main-room ceiling and supporting nonstructural finish.'),
('HA-2026-00397', 'DW-00047-B', 'Repair damaged roof covering above the sleeping area.'),
('HA-2026-00398', 'DW-00148-A', 'Repair the kitchen roof and rainwater drainage connection.'),
('HA-2026-00400', 'DW-00157-A', 'Restore the damaged floor section and secure loose wall boards.'),
('HA-2026-00404', 'DW-00171-A', 'Replace deteriorated wall panels and restore the affected partition.'),
('HA-2026-00406', 'DW-00208-A', 'Repair damaged roof covering above the sleeping area.'),
('HA-2026-00408', 'DW-00059-B', 'Restore the damaged floor section and secure loose wall boards.'),
('HA-2026-00411', 'DW-00209-A', 'Replace weather-damaged door and window frames.'),
('HA-2026-00412', 'DW-00011-B', 'Restore the damaged floor section and secure loose wall boards.'),
('HA-2026-00415', 'DW-00201-A', 'Repair the main-room ceiling and supporting nonstructural finish.'),
('HA-2026-00417', 'DW-00051-A', 'Restore the wash area flooring and damaged wall finish.'),
('HA-2026-00421', 'DW-00123-A', 'Restore the wash area flooring and damaged wall finish.'),
('HA-2026-00422', 'DW-00119-A', 'Repair damaged roof covering above the sleeping area.'),
('HA-2026-00425', 'DW-00149-A', 'Replace weather-damaged door and window frames.'),
('HA-2026-00430', 'DW-00133-A', 'Repair the main-room ceiling and supporting nonstructural finish.'),
('HA-2026-00434', 'DW-00118-A', 'Replace weather-damaged door and window frames.'),
('HA-2026-00435', 'DW-00059-A', 'Restore the wash area flooring and damaged wall finish.'),
('HA-2026-00437', 'DW-00085-B', 'Repair the main-room ceiling and supporting nonstructural finish.'),
('HA-2026-00438', 'DW-00181-A', 'Replace deteriorated wall panels and restore the affected partition.'),
('HA-2026-00446', 'DW-00092-A', 'Repair damaged roof covering above the sleeping area.'),
('HA-2026-00448', 'DW-00128-A', 'Repair the main-room ceiling and supporting nonstructural finish.'),
('HA-2026-00451', 'DW-00089-A', 'Replace deteriorated wall panels and restore the affected partition.'),
('HA-2026-00452', 'DW-00128-B', 'Repair damaged roof covering above the sleeping area.'),
('HA-2026-00453', 'DW-00124-A', 'Repair the leaking roof and damaged ceiling in the main room.'),
('HA-2026-00454', 'DW-00138-B', 'Replace weather-damaged door and window frames.'),
('HA-2026-00455', 'DW-00133-B', 'Repair damaged roof covering above the sleeping area.'),
('HA-2026-00456', 'DW-00227-A', 'Replace deteriorated wall panels and restore the affected partition.'),
('HA-2026-00458', 'DW-00043-B', 'Repair the main-room ceiling and supporting nonstructural finish.'),
('HA-2026-00466', 'DW-00093-A', 'Repair the leaking roof and damaged ceiling in the main room.');

INSERT INTO repairapps (app_no, propref, workdesc) VALUES
('HA-2026-00467', 'DW-00083-A', 'Repair the leaking roof and damaged ceiling in the main room.'),
('HA-2026-00471', 'DW-00043-A', 'Repair the leaking roof and damaged ceiling in the main room.'),
('HA-2026-00472', 'DW-00041-A', 'Repair the leaking roof and damaged ceiling in the main room.'),
('HA-2026-00473', 'DW-00072-B', 'Repair damaged roof covering above the sleeping area.'),
('HA-2026-00482', 'DW-00160-A', 'Repair the leaking roof and damaged ceiling in the main room.'),
('HA-2026-00485', 'DW-00232-B', 'Replace weather-damaged door and window frames.'),
('HA-2026-00486', 'DW-00137-A', 'Restore the wash area flooring and damaged wall finish.'),
('HA-2026-00493', 'DW-00207-B', 'Repair damaged roof covering above the sleeping area.'),
('HA-2026-00496', 'DW-00034-A', 'Replace deteriorated wall panels and restore the affected partition.'),
('HA-2026-00497', 'DW-00197-B', 'Replace weather-damaged door and window frames.'),
('HA-2026-00499', 'DW-00134-B', 'Replace deteriorated wall panels and restore the affected partition.'),
('HA-2026-00512', 'DW-00209-B', 'Replace deteriorated wall panels and restore the affected partition.'),
('HA-2026-00517', 'DW-00097-B', 'Replace deteriorated wall panels and restore the affected partition.'),
('HA-2026-00518', 'DW-00032-A', 'Restore the damaged floor section and secure loose wall boards.'),
('HA-2026-00519', 'DW-00186-B', 'Restore the wash area flooring and damaged wall finish.'),
('HA-2026-00522', 'DW-00212-A', 'Replace deteriorated wall panels and restore the affected partition.'),
('HA-2026-00527', 'DW-00009-B', 'Replace weather-damaged door and window frames.'),
('HA-2026-00528', 'DW-00199-A', 'Repair the main-room ceiling and supporting nonstructural finish.'),
('HA-2026-00529', 'DW-00201-B', 'Repair the main-room ceiling and supporting nonstructural finish.'),
('HA-2026-00532', 'DW-00196-A', 'Repair damaged roof covering above the sleeping area.'),
('HA-2026-00533', 'DW-00053-A', 'Repair damaged roof covering above the sleeping area.'),
('HA-2026-00535', 'DW-00195-A', 'Restore the wash area flooring and damaged wall finish.'),
('HA-2026-00537', 'DW-00083-B', 'Restore the wash area flooring and damaged wall finish.'),
('HA-2026-00542', 'DW-00056-A', 'Restore the wash area flooring and damaged wall finish.'),
('HA-2026-00543', 'DW-00222-B', 'Repair the leaking roof and damaged ceiling in the main room.'),
('HA-2026-00544', 'DW-00172-B', 'Restore the damaged floor section and secure loose wall boards.'),
('HA-2026-00545', 'DW-00111-B', 'Repair the leaking roof and damaged ceiling in the main room.'),
('HA-2026-00546', 'DW-00060-A', 'Replace weather-damaged door and window frames.'),
('HA-2026-00549', 'DW-00009-A', 'Replace weather-damaged door and window frames.'),
('HA-2026-00550', 'DW-00076-A', 'Repair the leaking roof and damaged ceiling in the main room.'),
('HA-2026-00555', 'DW-00214-A', 'Repair the leaking roof and damaged ceiling in the main room.'),
('HA-2026-00556', 'DW-00172-B', 'Repair the main-room ceiling and supporting nonstructural finish.'),
('HA-2026-00559', 'DW-00230-A', 'Restore the damaged floor section and secure loose wall boards.'),
('HA-2026-00560', 'DW-00214-B', 'Repair the kitchen roof and rainwater drainage connection.'),
('HA-2026-00562', 'DW-00177-A', 'Restore the damaged floor section and secure loose wall boards.'),
('HA-2026-00568', 'DW-00040-A', 'Restore the damaged floor section and secure loose wall boards.'),
('HA-2026-00572', 'DW-00198-A', 'Replace deteriorated wall panels and restore the affected partition.'),
('HA-2026-00574', 'DW-00165-A', 'Restore the damaged floor section and secure loose wall boards.'),
('HA-2026-00577', 'DW-00047-A', 'Replace weather-damaged door and window frames.');

INSERT INTO housingunits (unit_no, projcode, address, typecode, floorar, capacity, statcode, recdate) VALUES
('HU-00001', 'PR01', 'Block 1 Lot 1, Narra Homes', 'ROW', 36, 6, 'OCC', '2024-04-20'),
('HU-00002', 'PR01', 'Block 1 Lot 2, Narra Homes', 'ROW', 36, 5, 'OCC', '2024-05-29'),
('HU-00003', 'PR01', 'Block 1 Lot 3, Narra Homes', 'ROW', 48, 6, 'OCC', '2024-07-26'),
('HU-00004', 'PR01', 'Building 1, Unit 04, Narra Homes', 'APT', 45, 4, 'AVL', '2024-10-02'),
('HU-00005', 'PR01', 'Block 1 Lot 5, Narra Homes', 'ROW', 32, 8, 'RSV', '2024-04-30'),
('HU-00006', 'PR01', 'Building 1, Unit 06, Narra Homes', 'APT', 30, 7, 'AVL', '2024-04-08'),
('HU-00007', 'PR01', 'Block 1 Lot 7, Narra Homes', 'ROW', 32, 4, 'AVL', '2024-08-12'),
('HU-00008', 'PR01', 'Building 1, Unit 08, Narra Homes', 'APT', 24, 4, 'RET', '2024-07-27'),
('HU-00009', 'PR01', 'Block 1 Lot 9, Narra Homes', 'ROW', 45, 8, 'AVL', '2024-07-26'),
('HU-00010', 'PR01', 'Block 1 Lot 10, Narra Homes', 'ROW', 45, 7, 'OCC', '2024-04-28'),
('HU-00011', 'PR01', 'Block 2 Lot 1, Narra Homes', 'ROW', 48, 7, 'AVL', '2024-06-21'),
('HU-00012', 'PR01', 'Block 2 Lot 2, Narra Homes', 'ROW', 30, 4, 'AVL', '2024-04-03'),
('HU-00013', 'PR01', 'Building 2, Unit 03, Narra Homes', 'APT', 40, 4, 'AVL', '2024-08-25'),
('HU-00014', 'PR01', 'Building 2, Unit 04, Narra Homes', 'APT', 45, 6, 'AVL', '2024-06-07'),
('HU-00015', 'PR01', 'Block 2 Lot 5, Narra Homes', 'ROW', 48, 7, 'MNT', '2024-10-21'),
('HU-00016', 'PR01', 'Block 2 Lot 6, Narra Homes', 'ROW', 45, 5, 'OCC', '2024-10-07'),
('HU-00017', 'PR01', 'Block 2 Lot 7, Narra Homes', 'ROW', 28, 7, 'AVL', '2024-04-14'),
('HU-00018', 'PR01', 'Block 2 Lot 8, Narra Homes', 'ROW', 45, 6, 'OCC', '2024-04-28'),
('HU-00019', 'PR01', 'Block 2 Lot 9, Narra Homes', 'ROW', 28, 7, 'OCC', '2024-06-19'),
('HU-00020', 'PR01', 'Block 2 Lot 10, Narra Homes', 'ROW', 48, 7, 'OCC', '2024-05-31'),
('HU-00021', 'PR01', 'Block 3 Lot 1, Narra Homes', 'ROW', 48, 5, 'OCC', '2024-05-13'),
('HU-00022', 'PR01', 'Block 3 Lot 2, Narra Homes', 'ROW', 32, 7, 'OCC', '2024-07-23'),
('HU-00023', 'PR01', 'Block 3 Lot 3, Narra Homes', 'DET', 24, 6, 'OCC', '2024-09-07'),
('HU-00024', 'PR01', 'Block 3 Lot 4, Narra Homes', 'DET', 28, 6, 'AVL', '2024-05-01'),
('HU-00025', 'PR01', 'Building 3, Unit 05, Narra Homes', 'APT', 28, 7, 'OCC', '2024-10-10'),
('HU-00026', 'PR01', 'Block 3 Lot 6, Narra Homes', 'ROW', 24, 8, 'AVL', '2024-06-06'),
('HU-00027', 'PR01', 'Block 3 Lot 7, Narra Homes', 'DET', 24, 4, 'AVL', '2024-09-09'),
('HU-00028', 'PR01', 'Building 3, Unit 08, Narra Homes', 'APT', 48, 6, 'RSV', '2024-06-24'),
('HU-00029', 'PR01', 'Block 3 Lot 9, Narra Homes', 'ROW', 28, 7, 'OCC', '2024-07-07'),
('HU-00030', 'PR01', 'Block 3 Lot 10, Narra Homes', 'DET', 40, 4, 'OCC', '2024-09-29'),
('HU-00031', 'PR01', 'Block 4 Lot 1, Narra Homes', 'ROW', 32, 8, 'RSV', '2024-07-04'),
('HU-00032', 'PR01', 'Block 4 Lot 2, Narra Homes', 'ROW', 48, 4, 'AVL', '2024-08-30'),
('HU-00033', 'PR01', 'Building 4, Unit 03, Narra Homes', 'APT', 32, 5, 'AVL', '2024-08-12'),
('HU-00034', 'PR01', 'Block 4 Lot 4, Narra Homes', 'ROW', 30, 6, 'OCC', '2024-10-13'),
('HU-00035', 'PR01', 'Block 4 Lot 5, Narra Homes', 'ROW', 48, 5, 'OCC', '2024-10-06'),
('HU-00036', 'PR01', 'Block 4 Lot 6, Narra Homes', 'ROW', 24, 7, 'OCC', '2024-03-31'),
('HU-00037', 'PR01', 'Block 4 Lot 7, Narra Homes', 'ROW', 40, 7, 'OCC', '2024-04-19'),
('HU-00038', 'PR01', 'Building 4, Unit 08, Narra Homes', 'APT', 24, 7, 'OCC', '2024-05-29'),
('HU-00039', 'PR01', 'Block 4 Lot 9, Narra Homes', 'ROW', 24, 6, 'OCC', '2024-09-08'),
('HU-00040', 'PR01', 'Block 4 Lot 10, Narra Homes', 'ROW', 45, 8, 'OCC', '2024-04-13'),
('HU-00041', 'PR02', 'Block 1 Lot 1, Masinop Residences', 'DET', 24, 5, 'AVL', '2024-06-11'),
('HU-00042', 'PR02', 'Block 1 Lot 2, Masinop Residences', 'ROW', 48, 8, 'OCC', '2024-06-08'),
('HU-00043', 'PR02', 'Block 1 Lot 3, Masinop Residences', 'DET', 40, 8, 'OCC', '2024-09-08'),
('HU-00044', 'PR02', 'Block 1 Lot 4, Masinop Residences', 'ROW', 48, 7, 'OCC', '2024-07-03'),
('HU-00045', 'PR02', 'Block 1 Lot 5, Masinop Residences', 'ROW', 24, 7, 'OCC', '2024-08-08'),
('HU-00046', 'PR02', 'Block 1 Lot 6, Masinop Residences', 'DET', 30, 8, 'RSV', '2024-10-21'),
('HU-00047', 'PR02', 'Block 1 Lot 7, Masinop Residences', 'DET', 36, 4, 'AVL', '2024-06-29'),
('HU-00048', 'PR02', 'Building 1, Unit 08, Masinop Residences', 'APT', 36, 5, 'AVL', '2024-04-20'),
('HU-00049', 'PR02', 'Block 1 Lot 9, Masinop Residences', 'DET', 40, 6, 'OCC', '2024-05-06'),
('HU-00050', 'PR02', 'Block 1 Lot 10, Masinop Residences', 'DET', 24, 8, 'AVL', '2024-05-07'),
('HU-00051', 'PR02', 'Block 2 Lot 1, Masinop Residences', 'ROW', 48, 6, 'AVL', '2024-06-28'),
('HU-00052', 'PR02', 'Block 2 Lot 2, Masinop Residences', 'ROW', 24, 8, 'AVL', '2024-05-18'),
('HU-00053', 'PR02', 'Block 2 Lot 3, Masinop Residences', 'ROW', 40, 4, 'OCC', '2024-09-02'),
('HU-00054', 'PR02', 'Block 2 Lot 4, Masinop Residences', 'ROW', 30, 5, 'AVL', '2024-04-28'),
('HU-00055', 'PR02', 'Block 2 Lot 5, Masinop Residences', 'ROW', 40, 7, 'OCC', '2024-05-13'),
('HU-00056', 'PR02', 'Block 2 Lot 6, Masinop Residences', 'ROW', 24, 4, 'AVL', '2024-07-06'),
('HU-00057', 'PR02', 'Building 2, Unit 07, Masinop Residences', 'APT', 45, 8, 'RSV', '2024-04-28'),
('HU-00058', 'PR02', 'Block 2 Lot 8, Masinop Residences', 'ROW', 36, 4, 'OCC', '2024-08-06'),
('HU-00059', 'PR02', 'Block 2 Lot 9, Masinop Residences', 'ROW', 28, 6, 'AVL', '2024-06-03'),
('HU-00060', 'PR02', 'Building 2, Unit 10, Masinop Residences', 'APT', 48, 4, 'AVL', '2024-06-12'),
('HU-00061', 'PR02', 'Building 3, Unit 01, Masinop Residences', 'APT', 30, 7, 'OCC', '2024-06-09'),
('HU-00062', 'PR02', 'Block 3 Lot 2, Masinop Residences', 'ROW', 45, 5, 'OCC', '2024-07-08'),
('HU-00063', 'PR02', 'Block 3 Lot 3, Masinop Residences', 'ROW', 36, 4, 'MNT', '2024-08-14'),
('HU-00064', 'PR02', 'Block 3 Lot 4, Masinop Residences', 'ROW', 48, 5, 'AVL', '2024-07-16'),
('HU-00065', 'PR02', 'Building 3, Unit 05, Masinop Residences', 'APT', 30, 6, 'OCC', '2024-10-06'),
('HU-00066', 'PR02', 'Building 3, Unit 06, Masinop Residences', 'APT', 48, 7, 'AVL', '2024-10-05'),
('HU-00067', 'PR02', 'Building 3, Unit 07, Masinop Residences', 'APT', 24, 8, 'OCC', '2024-08-18'),
('HU-00068', 'PR02', 'Block 3 Lot 8, Masinop Residences', 'ROW', 40, 8, 'OCC', '2024-08-01'),
('HU-00069', 'PR02', 'Block 3 Lot 9, Masinop Residences', 'ROW', 32, 4, 'OCC', '2024-08-30'),
('HU-00070', 'PR02', 'Block 3 Lot 10, Masinop Residences', 'ROW', 30, 4, 'AVL', '2024-10-12'),
('HU-00071', 'PR02', 'Block 4 Lot 1, Masinop Residences', 'ROW', 24, 6, 'OCC', '2024-09-23'),
('HU-00072', 'PR02', 'Building 4, Unit 02, Masinop Residences', 'APT', 40, 8, 'OCC', '2024-08-26'),
('HU-00073', 'PR02', 'Block 4 Lot 3, Masinop Residences', 'ROW', 32, 8, 'OCC', '2024-04-01'),
('HU-00074', 'PR02', 'Block 4 Lot 4, Masinop Residences', 'ROW', 30, 7, 'OCC', '2024-07-28'),
('HU-00075', 'PR02', 'Block 4 Lot 5, Masinop Residences', 'ROW', 30, 4, 'AVL', '2024-06-09'),
('HU-00076', 'PR02', 'Block 4 Lot 6, Masinop Residences', 'DET', 45, 6, 'OCC', '2024-09-09'),
('HU-00077', 'PR02', 'Block 4 Lot 7, Masinop Residences', 'ROW', 28, 5, 'AVL', '2024-07-12'),
('HU-00078', 'PR02', 'Block 4 Lot 8, Masinop Residences', 'ROW', 24, 8, 'OCC', '2024-07-31'),
('HU-00079', 'PR02', 'Block 4 Lot 9, Masinop Residences', 'DET', 48, 7, 'OCC', '2024-09-20'),
('HU-00080', 'PR02', 'Block 4 Lot 10, Masinop Residences', 'ROW', 32, 7, 'AVL', '2024-04-02'),
('HU-00081', 'PR03', 'Building 1, Unit 01, Pag-asa Community', 'APT', 36, 7, 'AVL', '2024-05-24'),
('HU-00082', 'PR03', 'Block 1 Lot 2, Pag-asa Community', 'ROW', 28, 4, 'OCC', '2024-07-01'),
('HU-00083', 'PR03', 'Block 1 Lot 3, Pag-asa Community', 'ROW', 40, 5, 'OCC', '2024-08-20'),
('HU-00084', 'PR03', 'Block 1 Lot 4, Pag-asa Community', 'ROW', 48, 8, 'OCC', '2024-09-08'),
('HU-00085', 'PR03', 'Block 1 Lot 5, Pag-asa Community', 'ROW', 24, 7, 'MNT', '2024-06-12'),
('HU-00086', 'PR03', 'Block 1 Lot 6, Pag-asa Community', 'ROW', 24, 8, 'RSV', '2024-05-12'),
('HU-00087', 'PR03', 'Block 1 Lot 7, Pag-asa Community', 'ROW', 24, 5, 'AVL', '2024-08-15'),
('HU-00088', 'PR03', 'Block 1 Lot 8, Pag-asa Community', 'ROW', 48, 8, 'AVL', '2024-09-24'),
('HU-00089', 'PR03', 'Block 1 Lot 9, Pag-asa Community', 'DET', 28, 5, 'OCC', '2024-07-16'),
('HU-00090', 'PR03', 'Block 1 Lot 10, Pag-asa Community', 'DET', 36, 6, 'OCC', '2024-04-11'),
('HU-00091', 'PR03', 'Building 2, Unit 01, Pag-asa Community', 'APT', 32, 8, 'OCC', '2024-10-10'),
('HU-00092', 'PR03', 'Block 2 Lot 2, Pag-asa Community', 'ROW', 30, 5, 'OCC', '2024-04-13'),
('HU-00093', 'PR03', 'Building 2, Unit 03, Pag-asa Community', 'APT', 30, 4, 'OCC', '2024-06-08'),
('HU-00094', 'PR03', 'Block 2 Lot 4, Pag-asa Community', 'ROW', 40, 4, 'OCC', '2024-07-16'),
('HU-00095', 'PR03', 'Block 2 Lot 5, Pag-asa Community', 'DET', 36, 7, 'MNT', '2024-09-30'),
('HU-00096', 'PR03', 'Building 2, Unit 06, Pag-asa Community', 'APT', 32, 7, 'OCC', '2024-04-13'),
('HU-00097', 'PR03', 'Building 2, Unit 07, Pag-asa Community', 'APT', 36, 8, 'OCC', '2024-09-28'),
('HU-00098', 'PR03', 'Block 2 Lot 8, Pag-asa Community', 'DET', 32, 4, 'OCC', '2024-10-15'),
('HU-00099', 'PR03', 'Block 2 Lot 9, Pag-asa Community', 'DET', 40, 4, 'AVL', '2024-04-21'),
('HU-00100', 'PR03', 'Block 2 Lot 10, Pag-asa Community', 'DET', 48, 4, 'OCC', '2024-10-15');

INSERT INTO housingunits (unit_no, projcode, address, typecode, floorar, capacity, statcode, recdate) VALUES
('HU-00101', 'PR03', 'Block 3 Lot 1, Pag-asa Community', 'ROW', 48, 4, 'AVL', '2024-10-08'),
('HU-00102', 'PR03', 'Block 3 Lot 2, Pag-asa Community', 'ROW', 24, 5, 'AVL', '2024-04-18'),
('HU-00103', 'PR03', 'Block 3 Lot 3, Pag-asa Community', 'ROW', 45, 5, 'AVL', '2024-03-30'),
('HU-00104', 'PR03', 'Block 3 Lot 4, Pag-asa Community', 'DET', 48, 5, 'OCC', '2024-07-27'),
('HU-00105', 'PR03', 'Block 3 Lot 5, Pag-asa Community', 'ROW', 40, 6, 'OCC', '2024-09-23'),
('HU-00106', 'PR03', 'Block 3 Lot 6, Pag-asa Community', 'ROW', 48, 6, 'OCC', '2024-08-09'),
('HU-00107', 'PR03', 'Building 3, Unit 07, Pag-asa Community', 'APT', 36, 4, 'OCC', '2024-07-17'),
('HU-00108', 'PR03', 'Building 3, Unit 08, Pag-asa Community', 'APT', 30, 4, 'OCC', '2024-10-20'),
('HU-00109', 'PR03', 'Block 3 Lot 9, Pag-asa Community', 'DET', 30, 6, 'RSV', '2024-07-02'),
('HU-00110', 'PR03', 'Block 3 Lot 10, Pag-asa Community', 'ROW', 40, 6, 'AVL', '2024-04-02'),
('HU-00111', 'PR03', 'Block 4 Lot 1, Pag-asa Community', 'ROW', 45, 4, 'OCC', '2024-06-05'),
('HU-00112', 'PR03', 'Block 4 Lot 2, Pag-asa Community', 'ROW', 36, 4, 'RSV', '2024-04-10'),
('HU-00113', 'PR03', 'Block 4 Lot 3, Pag-asa Community', 'ROW', 32, 4, 'RSV', '2024-07-19'),
('HU-00114', 'PR03', 'Block 4 Lot 4, Pag-asa Community', 'ROW', 48, 4, 'OCC', '2024-06-15'),
('HU-00115', 'PR03', 'Block 4 Lot 5, Pag-asa Community', 'ROW', 48, 4, 'AVL', '2024-04-18'),
('HU-00116', 'PR03', 'Block 4 Lot 6, Pag-asa Community', 'ROW', 45, 6, 'OCC', '2024-09-16'),
('HU-00117', 'PR03', 'Block 4 Lot 7, Pag-asa Community', 'ROW', 40, 5, 'RSV', '2024-06-11'),
('HU-00118', 'PR03', 'Building 4, Unit 08, Pag-asa Community', 'APT', 28, 6, 'MNT', '2024-07-07'),
('HU-00119', 'PR03', 'Block 4 Lot 9, Pag-asa Community', 'ROW', 32, 5, 'OCC', '2024-05-14'),
('HU-00120', 'PR03', 'Block 4 Lot 10, Pag-asa Community', 'ROW', 36, 4, 'OCC', '2024-07-11'),
('HU-00121', 'PR04', 'Block 1 Lot 1, Silangan Housing', 'ROW', 48, 5, 'OCC', '2024-10-14'),
('HU-00122', 'PR04', 'Block 1 Lot 2, Silangan Housing', 'ROW', 30, 5, 'AVL', '2024-08-13'),
('HU-00123', 'PR04', 'Block 1 Lot 3, Silangan Housing', 'ROW', 32, 6, 'RSV', '2024-04-27'),
('HU-00124', 'PR04', 'Block 1 Lot 4, Silangan Housing', 'ROW', 30, 4, 'OCC', '2024-08-02'),
('HU-00125', 'PR04', 'Block 1 Lot 5, Silangan Housing', 'ROW', 28, 7, 'AVL', '2024-03-27'),
('HU-00126', 'PR04', 'Block 1 Lot 6, Silangan Housing', 'ROW', 28, 5, 'AVL', '2024-08-01'),
('HU-00127', 'PR04', 'Block 1 Lot 7, Silangan Housing', 'ROW', 30, 6, 'RSV', '2024-04-08'),
('HU-00128', 'PR04', 'Building 1, Unit 08, Silangan Housing', 'APT', 45, 4, 'AVL', '2024-07-10'),
('HU-00129', 'PR04', 'Block 1 Lot 9, Silangan Housing', 'ROW', 30, 4, 'AVL', '2024-07-15'),
('HU-00130', 'PR04', 'Block 1 Lot 10, Silangan Housing', 'ROW', 30, 8, 'OCC', '2024-06-20'),
('HU-00131', 'PR04', 'Building 2, Unit 01, Silangan Housing', 'APT', 36, 6, 'OCC', '2024-08-02'),
('HU-00132', 'PR04', 'Block 2 Lot 2, Silangan Housing', 'ROW', 28, 8, 'OCC', '2024-10-05'),
('HU-00133', 'PR04', 'Block 2 Lot 3, Silangan Housing', 'ROW', 32, 7, 'RSV', '2024-07-29'),
('HU-00134', 'PR04', 'Block 2 Lot 4, Silangan Housing', 'ROW', 45, 7, 'AVL', '2024-06-25'),
('HU-00135', 'PR04', 'Block 2 Lot 5, Silangan Housing', 'ROW', 32, 7, 'OCC', '2024-04-24'),
('HU-00136', 'PR04', 'Block 2 Lot 6, Silangan Housing', 'DET', 28, 7, 'RSV', '2024-05-07'),
('HU-00137', 'PR04', 'Block 2 Lot 7, Silangan Housing', 'ROW', 32, 4, 'AVL', '2024-07-09'),
('HU-00138', 'PR04', 'Block 2 Lot 8, Silangan Housing', 'ROW', 28, 5, 'OCC', '2024-08-15'),
('HU-00139', 'PR04', 'Block 2 Lot 9, Silangan Housing', 'ROW', 30, 5, 'AVL', '2024-03-31'),
('HU-00140', 'PR04', 'Block 2 Lot 10, Silangan Housing', 'ROW', 45, 5, 'AVL', '2024-09-19'),
('HU-00141', 'PR04', 'Building 3, Unit 01, Silangan Housing', 'APT', 48, 4, 'AVL', '2024-09-16'),
('HU-00142', 'PR04', 'Building 3, Unit 02, Silangan Housing', 'APT', 32, 6, 'AVL', '2024-04-13'),
('HU-00143', 'PR04', 'Block 3 Lot 3, Silangan Housing', 'ROW', 32, 8, 'AVL', '2024-06-24'),
('HU-00144', 'PR04', 'Block 3 Lot 4, Silangan Housing', 'ROW', 48, 7, 'AVL', '2024-09-29'),
('HU-00145', 'PR04', 'Building 3, Unit 05, Silangan Housing', 'APT', 36, 8, 'AVL', '2024-05-03'),
('HU-00146', 'PR04', 'Block 3 Lot 6, Silangan Housing', 'ROW', 28, 5, 'AVL', '2024-09-29'),
('HU-00147', 'PR04', 'Building 3, Unit 07, Silangan Housing', 'APT', 28, 8, 'AVL', '2024-09-19'),
('HU-00148', 'PR04', 'Block 3 Lot 8, Silangan Housing', 'ROW', 48, 8, 'AVL', '2024-09-14'),
('HU-00149', 'PR04', 'Block 3 Lot 9, Silangan Housing', 'ROW', 48, 4, 'AVL', '2024-03-29'),
('HU-00150', 'PR04', 'Block 3 Lot 10, Silangan Housing', 'ROW', 32, 7, 'AVL', '2024-10-20'),
('HU-00151', 'PR04', 'Block 4 Lot 1, Silangan Housing', 'ROW', 48, 6, 'AVL', '2024-06-26'),
('HU-00152', 'PR04', 'Building 4, Unit 02, Silangan Housing', 'APT', 24, 5, 'AVL', '2024-10-07'),
('HU-00153', 'PR04', 'Block 4 Lot 3, Silangan Housing', 'ROW', 48, 6, 'AVL', '2024-08-15'),
('HU-00154', 'PR04', 'Block 4 Lot 4, Silangan Housing', 'ROW', 40, 4, 'RET', '2024-10-07'),
('HU-00155', 'PR04', 'Block 4 Lot 5, Silangan Housing', 'ROW', 30, 7, 'AVL', '2024-05-30');

INSERT INTO allocations (alloc_no, app_no, unit_no, allocdt, statcode, moveindt, enddate, remarks) VALUES
('AL-2024-00001', 'HA-2024-00006', 'HU-00011', '2024-11-29', 'END', '2024-12-18', '2025-03-19', 'Recorded occupancy ended after confirmed move-out.'),
('AL-2024-00002', 'HA-2024-00004', 'HU-00028', '2024-12-07', 'END', '2024-12-15', '2025-05-23', 'Allocation closed after the household vacated the unit.'),
('AL-2024-00003', 'HA-2024-00007', 'HU-00035', '2024-12-13', 'END', '2024-12-21', '2025-02-26', 'Allocation closed after the household vacated the unit.'),
('AL-2024-00004', 'HA-2024-00003', 'HU-00097', '2024-12-03', 'CAN', NULL, '2024-12-14', 'Household withdrew from this unit assignment before occupancy.'),
('AL-2024-00005', 'HA-2024-00002', 'HU-00042', '2024-12-11', 'OCC', '2024-12-19', NULL, NULL),
('AL-2024-00006', 'HA-2024-00015', 'HU-00102', '2024-12-25', 'CAN', NULL, '2025-01-10', 'Household withdrew from this unit assignment before occupancy.'),
('AL-2024-00007', 'HA-2024-00005', 'HU-00127', '2024-12-22', 'RSV', NULL, NULL, NULL),
('AL-2024-00008', 'HA-2024-00019', 'HU-00013', '2024-12-27', 'CAN', NULL, '2025-01-01', 'Reservation cancelled after the household requested another location.'),
('AL-2024-00009', 'HA-2024-00026', 'HU-00045', '2024-12-24', 'OCC', '2024-12-30', NULL, NULL),
('AL-2025-00010', 'HA-2024-00017', 'HU-00074', '2025-01-03', 'OCC', '2025-01-05', NULL, NULL),
('AL-2024-00011', 'HA-2024-00025', 'HU-00073', '2024-12-28', 'OCC', '2025-01-12', NULL, NULL),
('AL-2025-00012', 'HA-2024-00039', 'HU-00072', '2025-01-09', 'OCC', '2025-01-17', NULL, NULL),
('AL-2025-00013', 'HA-2024-00018', 'HU-00136', '2025-01-06', 'END', '2025-01-18', '2025-04-23', 'Recorded occupancy ended after confirmed move-out.'),
('AL-2025-00014', 'HA-2024-00038', 'HU-00098', '2025-01-01', 'OCC', '2025-01-13', NULL, NULL),
('AL-2024-00015', 'HA-2024-00034', 'HU-00085', '2024-12-31', 'END', '2025-01-09', '2025-03-15', 'Unit returned to the program following documented departure.'),
('AL-2025-00016', 'HA-2024-00041', 'HU-00091', '2025-01-18', 'END', '2025-02-05', '2025-06-12', 'Allocation closed after the household vacated the unit.'),
('AL-2025-00017', 'HA-2024-00033', 'HU-00029', '2025-01-31', 'END', '2025-02-13', '2025-08-26', 'Allocation closed after the household vacated the unit.'),
('AL-2025-00018', 'HA-2024-00009', 'HU-00135', '2025-01-29', 'OCC', '2025-02-01', NULL, NULL),
('AL-2025-00019', 'HA-2025-00059', 'HU-00076', '2025-01-30', 'END', '2025-02-08', '2025-06-20', 'Unit returned to the program following documented departure.'),
('AL-2025-00020', 'HA-2024-00027', 'HU-00122', '2025-01-30', 'CAN', NULL, '2025-02-08', 'Household declined the offered unit before moving in.'),
('AL-2025-00021', 'HA-2024-00027', 'HU-00092', '2025-02-20', 'OCC', '2025-03-07', NULL, NULL),
('AL-2025-00022', 'HA-2024-00047', 'HU-00062', '2025-01-28', 'END', '2025-02-06', '2025-05-22', 'Recorded occupancy ended after confirmed move-out.'),
('AL-2025-00023', 'HA-2024-00049', 'HU-00106', '2025-02-10', 'END', '2025-03-02', '2025-07-06', 'Allocation closed after the household vacated the unit.'),
('AL-2025-00024', 'HA-2025-00053', 'HU-00082', '2025-02-12', 'END', '2025-02-19', '2025-04-06', 'Recorded occupancy ended after confirmed move-out.'),
('AL-2025-00025', 'HA-2024-00032', 'HU-00061', '2025-02-11', 'END', '2025-03-01', '2025-07-24', 'Recorded occupancy ended after confirmed move-out.'),
('AL-2025-00026', 'HA-2024-00052', 'HU-00019', '2025-01-28', 'OCC', '2025-02-08', NULL, NULL),
('AL-2025-00027', 'HA-2025-00067', 'HU-00016', '2025-02-15', 'OCC', '2025-03-04', NULL, NULL),
('AL-2025-00028', 'HA-2024-00046', 'HU-00117', '2025-02-02', 'CAN', NULL, '2025-02-08', 'Household withdrew from this unit assignment before occupancy.'),
('AL-2025-00029', 'HA-2024-00046', 'HU-00010', '2025-02-27', 'END', '2025-03-14', '2025-08-01', 'Recorded occupancy ended after confirmed move-out.'),
('AL-2025-00030', 'HA-2025-00065', 'HU-00133', '2025-02-19', 'END', '2025-02-24', '2025-09-21', 'Recorded occupancy ended after confirmed move-out.'),
('AL-2025-00031', 'HA-2025-00066', 'HU-00102', '2025-02-11', 'CAN', NULL, '2025-02-21', 'Household withdrew from this unit assignment before occupancy.'),
('AL-2025-00032', 'HA-2025-00066', 'HU-00006', '2025-02-26', 'END', '2025-03-17', '2025-07-18', 'Recorded occupancy ended after confirmed move-out.'),
('AL-2025-00033', 'HA-2025-00070', 'HU-00079', '2025-02-24', 'OCC', '2025-03-13', NULL, NULL),
('AL-2025-00034', 'HA-2025-00071', 'HU-00039', '2025-02-12', 'END', '2025-02-21', '2025-06-27', 'Unit returned to the program following documented departure.'),
('AL-2025-00035', 'HA-2025-00074', 'HU-00116', '2025-02-11', 'OCC', '2025-02-27', NULL, NULL),
('AL-2025-00036', 'HA-2025-00058', 'HU-00071', '2025-03-15', 'END', '2025-03-21', '2025-08-31', 'Recorded occupancy ended after confirmed move-out.'),
('AL-2025-00037', 'HA-2025-00086', 'HU-00108', '2025-03-02', 'OCC', '2025-03-17', NULL, NULL),
('AL-2025-00038', 'HA-2025-00092', 'HU-00017', '2025-03-20', 'END', '2025-04-05', '2025-06-16', 'Allocation closed after the household vacated the unit.'),
('AL-2025-00039', 'HA-2025-00094', 'HU-00018', '2025-03-25', 'OCC', '2025-04-01', NULL, NULL),
('AL-2025-00040', 'HA-2025-00102', 'HU-00038', '2025-03-18', 'OCC', '2025-03-20', NULL, NULL),
('AL-2025-00041', 'HA-2025-00091', 'HU-00101', '2025-03-15', 'CAN', NULL, '2025-03-19', 'Household declined the offered unit before moving in.'),
('AL-2025-00042', 'HA-2025-00088', 'HU-00099', '2025-04-04', 'END', '2025-04-21', '2025-08-27', 'Allocation closed after the household vacated the unit.'),
('AL-2025-00043', 'HA-2025-00085', 'HU-00040', '2025-03-23', 'END', '2025-03-28', '2025-09-12', 'Unit returned to the program following documented departure.'),
('AL-2025-00044', 'HA-2025-00098', 'HU-00051', '2025-03-25', 'END', '2025-04-10', '2025-07-03', 'Allocation closed after the household vacated the unit.'),
('AL-2025-00045', 'HA-2025-00078', 'HU-00033', '2025-04-14', 'END', '2025-05-01', '2025-11-09', 'Unit returned to the program following documented departure.'),
('AL-2025-00046', 'HA-2025-00077', 'HU-00052', '2025-04-08', 'CAN', NULL, '2025-04-15', 'Household withdrew from this unit assignment before occupancy.'),
('AL-2025-00047', 'HA-2025-00077', 'HU-00104', '2025-04-26', 'CAN', NULL, '2025-04-30', 'Household withdrew from this unit assignment before occupancy.'),
('AL-2025-00048', 'HA-2025-00082', 'HU-00097', '2025-04-26', 'END', '2025-05-09', '2025-11-17', 'Unit returned to the program following documented departure.'),
('AL-2025-00049', 'HA-2025-00093', 'HU-00023', '2025-05-02', 'CAN', NULL, '2025-05-15', 'Household withdrew from this unit assignment before occupancy.'),
('AL-2025-00050', 'HA-2025-00118', 'HU-00030', '2025-04-22', 'OCC', '2025-05-08', NULL, NULL),
('AL-2025-00051', 'HA-2025-00121', 'HU-00126', '2025-05-04', 'CAN', NULL, '2025-05-13', 'Household declined the offered unit before moving in.'),
('AL-2025-00052', 'HA-2025-00128', 'HU-00026', '2025-05-01', 'END', '2025-05-20', '2025-12-06', 'Unit returned to the program following documented departure.'),
('AL-2025-00053', 'HA-2025-00132', 'HU-00134', '2025-05-08', 'CAN', NULL, '2025-05-12', 'Household declined the offered unit before moving in.'),
('AL-2025-00054', 'HA-2025-00136', 'HU-00105', '2025-05-09', 'END', '2025-05-21', '2025-07-12', 'Recorded occupancy ended after confirmed move-out.'),
('AL-2025-00055', 'HA-2025-00126', 'HU-00094', '2025-05-10', 'OCC', '2025-05-23', NULL, NULL),
('AL-2025-00056', 'HA-2025-00129', 'HU-00023', '2025-05-16', 'END', '2025-05-21', '2025-09-13', 'Unit returned to the program following documented departure.'),
('AL-2025-00057', 'HA-2025-00147', 'HU-00053', '2025-05-20', 'CAN', NULL, '2025-06-05', 'Household declined the offered unit before moving in.'),
('AL-2025-00058', 'HA-2025-00146', 'HU-00028', '2025-06-02', 'CAN', NULL, '2025-06-18', 'Reservation cancelled after the household requested another location.'),
('AL-2025-00059', 'HA-2025-00146', 'HU-00003', '2025-06-26', 'OCC', '2025-07-14', NULL, NULL),
('AL-2025-00060', 'HA-2025-00153', 'HU-00102', '2025-05-21', 'END', '2025-05-27', '2025-12-20', 'Allocation closed after the household vacated the unit.'),
('AL-2025-00061', 'HA-2025-00139', 'HU-00058', '2025-06-09', 'OCC', '2025-06-17', NULL, NULL),
('AL-2025-00062', 'HA-2025-00140', 'HU-00125', '2025-06-16', 'END', '2025-07-02', '2025-11-05', 'Unit returned to the program following documented departure.'),
('AL-2025-00063', 'HA-2025-00174', 'HU-00093', '2025-06-26', 'END', '2025-07-16', '2026-01-23', 'Unit returned to the program following documented departure.'),
('AL-2025-00064', 'HA-2025-00151', 'HU-00080', '2025-07-14', 'END', '2025-07-29', '2025-12-24', 'Allocation closed after the household vacated the unit.'),
('AL-2025-00065', 'HA-2025-00143', 'HU-00101', '2025-07-12', 'CAN', NULL, '2025-07-25', 'Household declined the offered unit before moving in.'),
('AL-2025-00066', 'HA-2025-00190', 'HU-00118', '2025-07-17', 'END', '2025-07-28', '2025-10-22', 'Unit returned to the program following documented departure.'),
('AL-2025-00067', 'HA-2025-00192', 'HU-00031', '2025-07-25', 'END', '2025-07-30', '2026-01-24', 'Recorded occupancy ended after confirmed move-out.'),
('AL-2025-00068', 'HA-2025-00184', 'HU-00105', '2025-08-12', 'OCC', '2025-08-14', NULL, NULL),
('AL-2025-00069', 'HA-2025-00206', 'HU-00044', '2025-08-13', 'END', '2025-08-25', '2026-01-12', 'Allocation closed after the household vacated the unit.'),
('AL-2025-00070', 'HA-2025-00196', 'HU-00131', '2025-08-18', 'OCC', '2025-08-23', NULL, NULL),
('AL-2025-00071', 'HA-2025-00201', 'HU-00012', '2025-07-30', 'CAN', NULL, '2025-08-15', 'Reservation cancelled after the household requested another location.'),
('AL-2025-00072', 'HA-2025-00185', 'HU-00132', '2025-08-18', 'OCC', '2025-09-05', NULL, NULL),
('AL-2025-00073', 'HA-2025-00214', 'HU-00028', '2025-08-14', 'CAN', NULL, '2025-08-20', 'Household withdrew from this unit assignment before occupancy.'),
('AL-2025-00074', 'HA-2025-00213', 'HU-00014', '2025-08-09', 'END', '2025-08-17', '2025-11-02', 'Allocation closed after the household vacated the unit.'),
('AL-2025-00075', 'HA-2025-00218', 'HU-00049', '2025-08-13', 'OCC', '2025-08-17', NULL, NULL),
('AL-2025-00076', 'HA-2025-00227', 'HU-00054', '2025-08-14', 'END', '2025-08-22', '2025-12-09', 'Unit returned to the program following documented departure.'),
('AL-2025-00077', 'HA-2025-00222', 'HU-00138', '2025-08-18', 'END', '2025-08-23', '2025-11-14', 'Recorded occupancy ended after confirmed move-out.'),
('AL-2025-00078', 'HA-2025-00207', 'HU-00005', '2025-08-30', 'END', '2025-09-07', '2025-11-04', 'Allocation closed after the household vacated the unit.'),
('AL-2025-00079', 'HA-2025-00216', 'HU-00034', '2025-08-27', 'OCC', '2025-09-03', NULL, NULL),
('AL-2025-00080', 'HA-2025-00210', 'HU-00123', '2025-08-24', 'END', '2025-09-07', '2025-12-07', 'Allocation closed after the household vacated the unit.'),
('AL-2025-00081', 'HA-2025-00241', 'HU-00056', '2025-09-03', 'END', '2025-09-12', '2026-02-06', 'Recorded occupancy ended after confirmed move-out.'),
('AL-2025-00082', 'HA-2025-00233', 'HU-00017', '2025-09-07', 'CAN', NULL, '2025-09-19', 'Household declined the offered unit before moving in.'),
('AL-2025-00083', 'HA-2025-00247', 'HU-00039', '2025-09-05', 'OCC', '2025-09-23', NULL, NULL),
('AL-2025-00084', 'HA-2025-00237', 'HU-00136', '2025-09-24', 'END', '2025-10-05', '2025-12-04', 'Recorded occupancy ended after confirmed move-out.'),
('AL-2025-00085', 'HA-2025-00217', 'HU-00009', '2025-09-26', 'END', '2025-10-05', '2026-03-22', 'Allocation closed after the household vacated the unit.'),
('AL-2025-00086', 'HA-2025-00221', 'HU-00053', '2025-09-20', 'OCC', '2025-09-24', NULL, NULL),
('AL-2025-00087', 'HA-2025-00209', 'HU-00023', '2025-09-30', 'OCC', '2025-10-13', NULL, NULL),
('AL-2025-00088', 'HA-2025-00251', 'HU-00029', '2025-09-28', 'OCC', '2025-10-01', NULL, NULL),
('AL-2025-00089', 'HA-2025-00263', 'HU-00013', '2025-09-18', 'END', '2025-10-01', '2026-04-15', 'Unit returned to the program following documented departure.'),
('AL-2025-00090', 'HA-2025-00212', 'HU-00006', '2025-09-29', 'END', '2025-10-13', '2026-01-26', 'Allocation closed after the household vacated the unit.'),
('AL-2025-00091', 'HA-2025-00264', 'HU-00084', '2025-10-06', 'OCC', '2025-10-20', NULL, NULL),
('AL-2025-00092', 'HA-2025-00234', 'HU-00111', '2025-09-22', 'OCC', '2025-09-28', NULL, NULL),
('AL-2025-00093', 'HA-2025-00267', 'HU-00069', '2025-09-27', 'CAN', NULL, '2025-10-06', 'Reservation cancelled after the household requested another location.'),
('AL-2025-00094', 'HA-2025-00276', 'HU-00088', '2025-09-28', 'END', '2025-10-07', '2026-01-14', 'Allocation closed after the household vacated the unit.'),
('AL-2025-00095', 'HA-2025-00258', 'HU-00035', '2025-10-17', 'CAN', NULL, '2025-10-30', 'Household declined the offered unit before moving in.'),
('AL-2025-00096', 'HA-2025-00270', 'HU-00140', '2025-10-21', 'END', '2025-10-26', '2026-04-03', 'Recorded occupancy ended after confirmed move-out.'),
('AL-2025-00097', 'HA-2025-00259', 'HU-00011', '2025-10-17', 'END', '2025-10-24', '2026-01-24', 'Allocation closed after the household vacated the unit.'),
('AL-2025-00098', 'HA-2025-00235', 'HU-00109', '2025-10-22', 'END', '2025-11-02', '2026-04-17', 'Recorded occupancy ended after confirmed move-out.'),
('AL-2025-00099', 'HA-2025-00257', 'HU-00036', '2025-10-27', 'OCC', '2025-11-07', NULL, NULL),
('AL-2025-00100', 'HA-2025-00281', 'HU-00021', '2025-10-14', 'END', '2025-10-25', '2026-05-25', 'Recorded occupancy ended after confirmed move-out.');

INSERT INTO allocations (alloc_no, app_no, unit_no, allocdt, statcode, moveindt, enddate, remarks) VALUES
('AL-2025-00101', 'HA-2025-00282', 'HU-00128', '2025-10-14', 'END', '2025-10-23', '2026-02-11', 'Unit returned to the program following documented departure.'),
('AL-2025-00102', 'HA-2025-00236', 'HU-00032', '2025-10-29', 'CAN', NULL, '2025-11-15', 'Household withdrew from this unit assignment before occupancy.'),
('AL-2025-00103', 'HA-2025-00290', 'HU-00015', '2025-11-06', 'CAN', NULL, '2025-11-10', 'Household declined the offered unit before moving in.'),
('AL-2025-00104', 'HA-2025-00290', 'HU-00087', '2025-11-19', 'END', '2025-11-30', '2026-04-13', 'Recorded occupancy ended after confirmed move-out.'),
('AL-2025-00105', 'HA-2025-00289', 'HU-00043', '2025-10-26', 'CAN', NULL, '2025-11-10', 'Reservation cancelled after the household requested another location.'),
('AL-2025-00106', 'HA-2025-00289', 'HU-00005', '2025-11-24', 'RSV', NULL, NULL, NULL),
('AL-2025-00107', 'HA-2025-00272', 'HU-00002', '2025-11-11', 'OCC', '2025-11-25', NULL, NULL),
('AL-2025-00108', 'HA-2025-00298', 'HU-00134', '2025-11-29', 'CAN', NULL, '2025-12-17', 'Reservation cancelled after the household requested another location.'),
('AL-2026-00109', 'HA-2025-00298', 'HU-00020', '2026-01-04', 'END', '2026-01-11', '2026-03-22', 'Unit returned to the program following documented departure.'),
('AL-2025-00110', 'HA-2025-00294', 'HU-00130', '2025-11-18', 'CAN', NULL, '2025-11-30', 'Household withdrew from this unit assignment before occupancy.'),
('AL-2025-00111', 'HA-2025-00294', 'HU-00062', '2025-12-05', 'OCC', '2025-12-18', NULL, NULL),
('AL-2025-00112', 'HA-2025-00303', 'HU-00113', '2025-11-25', 'RSV', NULL, NULL, NULL),
('AL-2025-00113', 'HA-2025-00296', 'HU-00010', '2025-12-14', 'OCC', '2025-12-19', NULL, NULL),
('AL-2025-00114', 'HA-2025-00313', 'HU-00070', '2025-11-27', 'CAN', NULL, '2025-12-09', 'Reservation cancelled after the household requested another location.'),
('AL-2025-00115', 'HA-2025-00313', 'HU-00114', '2025-12-15', 'OCC', '2025-12-17', NULL, NULL),
('AL-2025-00116', 'HA-2025-00300', 'HU-00097', '2025-12-15', 'OCC', '2025-12-28', NULL, NULL),
('AL-2025-00117', 'HA-2025-00301', 'HU-00037', '2025-12-13', 'CAN', NULL, '2025-12-29', 'Household withdrew from this unit assignment before occupancy.'),
('AL-2025-00118', 'HA-2025-00307', 'HU-00120', '2025-12-15', 'END', '2025-12-24', '2026-07-16', 'Unit returned to the program following documented departure.'),
('AL-2025-00119', 'HA-2025-00314', 'HU-00051', '2025-12-12', 'END', '2025-12-16', '2026-06-02', 'Allocation closed after the household vacated the unit.'),
('AL-2025-00120', 'HA-2025-00319', 'HU-00035', '2025-12-18', 'OCC', '2026-01-01', NULL, NULL),
('AL-2025-00121', 'HA-2025-00316', 'HU-00061', '2025-12-17', 'END', '2026-01-03', '2026-08-11', 'Recorded occupancy ended after confirmed move-out.'),
('AL-2026-00122', 'HA-2025-00335', 'HU-00086', '2026-01-14', 'END', '2026-02-02', '2026-07-31', 'Recorded occupancy ended after confirmed move-out.'),
('AL-2026-00123', 'HA-2025-00326', 'HU-00136', '2026-01-05', 'RSV', NULL, NULL, NULL),
('AL-2026-00124', 'HA-2025-00340', 'HU-00082', '2026-01-05', 'OCC', '2026-01-22', NULL, NULL),
('AL-2026-00125', 'HA-2025-00348', 'HU-00076', '2026-01-11', 'OCC', '2026-01-15', NULL, NULL),
('AL-2026-00126', 'HA-2025-00332', 'HU-00100', '2026-01-15', 'OCC', '2026-01-24', NULL, NULL),
('AL-2026-00127', 'HA-2025-00347', 'HU-00015', '2026-01-11', 'END', '2026-01-22', '2026-08-15', 'Unit returned to the program following documented departure.'),
('AL-2026-00128', 'HA-2025-00349', 'HU-00040', '2026-02-07', 'OCC', '2026-02-11', NULL, NULL),
('AL-2026-00129', 'HA-2025-00346', 'HU-00085', '2026-02-05', 'CAN', NULL, '2026-02-16', 'Reservation cancelled after the household requested another location.'),
('AL-2026-00130', 'HA-2026-00355', 'HU-00001', '2026-01-19', 'OCC', '2026-01-31', NULL, NULL),
('AL-2026-00131', 'HA-2026-00356', 'HU-00069', '2026-02-11', 'OCC', '2026-02-22', NULL, NULL),
('AL-2026-00132', 'HA-2026-00360', 'HU-00078', '2026-02-21', 'END', '2026-02-26', '2026-09-16', 'Recorded occupancy ended after confirmed move-out.'),
('AL-2026-00133', 'HA-2026-00352', 'HU-00057', '2026-02-24', 'END', '2026-03-04', '2026-04-26', 'Allocation closed after the household vacated the unit.'),
('AL-2026-00134', 'HA-2026-00366', 'HU-00068', '2026-02-12', 'END', '2026-02-16', '2026-06-24', 'Unit returned to the program following documented departure.'),
('AL-2026-00135', 'HA-2026-00373', 'HU-00028', '2026-03-08', 'END', '2026-03-13', '2026-08-14', 'Unit returned to the program following documented departure.'),
('AL-2026-00136', 'HA-2026-00377', 'HU-00125', '2026-02-23', 'END', '2026-03-12', '2026-09-18', 'Recorded occupancy ended after confirmed move-out.'),
('AL-2026-00137', 'HA-2026-00369', 'HU-00091', '2026-02-17', 'END', '2026-03-07', '2026-06-23', 'Unit returned to the program following documented departure.'),
('AL-2026-00138', 'HA-2026-00371', 'HU-00121', '2026-03-07', 'OCC', '2026-03-24', NULL, NULL),
('AL-2026-00139', 'HA-2026-00372', 'HU-00011', '2026-02-25', 'END', '2026-03-02', '2026-09-13', 'Unit returned to the program following documented departure.'),
('AL-2026-00140', 'HA-2025-00343', 'HU-00090', '2026-03-04', 'OCC', '2026-03-18', NULL, NULL),
('AL-2026-00141', 'HA-2026-00383', 'HU-00017', '2026-03-13', 'END', '2026-03-24', '2026-06-12', 'Allocation closed after the household vacated the unit.'),
('AL-2026-00142', 'HA-2026-00381', 'HU-00081', '2026-03-17', 'END', '2026-03-30', '2026-05-16', 'Unit returned to the program following documented departure.'),
('AL-2026-00143', 'HA-2026-00370', 'HU-00063', '2026-03-19', 'CAN', NULL, '2026-03-26', 'Reservation cancelled after the household requested another location.'),
('AL-2026-00144', 'HA-2026-00392', 'HU-00041', '2026-03-18', 'END', '2026-04-04', '2026-10-20', 'Unit returned to the program following documented departure.'),
('AL-2026-00145', 'HA-2026-00351', 'HU-00093', '2026-03-28', 'OCC', '2026-03-30', NULL, NULL),
('AL-2026-00146', 'HA-2026-00386', 'HU-00020', '2026-04-01', 'END', '2026-04-17', '2026-06-25', 'Recorded occupancy ended after confirmed move-out.'),
('AL-2026-00147', 'HA-2026-00403', 'HU-00043', '2026-04-07', 'OCC', '2026-04-10', NULL, NULL),
('AL-2026-00148', 'HA-2026-00399', 'HU-00055', '2026-03-25', 'OCC', '2026-04-05', NULL, NULL),
('AL-2026-00149', 'HA-2026-00379', 'HU-00071', '2026-04-01', 'OCC', '2026-04-10', NULL, NULL),
('AL-2026-00150', 'HA-2026-00401', 'HU-00134', '2026-04-24', 'END', '2026-05-08', '2026-09-27', 'Recorded occupancy ended after confirmed move-out.'),
('AL-2026-00151', 'HA-2026-00388', 'HU-00014', '2026-04-24', 'CAN', NULL, '2026-05-03', 'Household declined the offered unit before moving in.'),
('AL-2026-00152', 'HA-2026-00419', 'HU-00008', '2026-04-11', 'END', '2026-05-01', '2026-09-10', 'Recorded occupancy ended after confirmed move-out.'),
('AL-2026-00153', 'HA-2026-00407', 'HU-00060', '2026-04-20', 'END', '2026-05-01', '2026-10-14', 'Unit returned to the program following documented departure.'),
('AL-2026-00154', 'HA-2026-00405', 'HU-00138', '2026-04-21', 'OCC', '2026-05-03', NULL, NULL),
('AL-2026-00155', 'HA-2026-00426', 'HU-00088', '2026-05-08', 'END', '2026-05-20', '2026-08-29', 'Recorded occupancy ended after confirmed move-out.'),
('AL-2026-00156', 'HA-2026-00416', 'HU-00025', '2026-05-19', 'END', '2026-06-02', '2026-07-24', 'Recorded occupancy ended after confirmed move-out.'),
('AL-2026-00157', 'HA-2026-00428', 'HU-00050', '2026-05-07', 'END', '2026-05-23', '2026-09-26', 'Allocation closed after the household vacated the unit.'),
('AL-2026-00158', 'HA-2026-00436', 'HU-00118', '2026-05-19', 'END', '2026-05-25', '2026-09-26', 'Recorded occupancy ended after confirmed move-out.'),
('AL-2026-00159', 'HA-2026-00420', 'HU-00089', '2026-05-23', 'CAN', NULL, '2026-06-08', 'Reservation cancelled after the household requested another location.'),
('AL-2026-00160', 'HA-2026-00423', 'HU-00067', '2026-05-18', 'OCC', '2026-05-30', NULL, NULL),
('AL-2026-00161', 'HA-2026-00433', 'HU-00096', '2026-05-17', 'OCC', '2026-05-27', NULL, NULL),
('AL-2026-00162', 'HA-2026-00427', 'HU-00044', '2026-05-28', 'CAN', NULL, '2026-06-01', 'Household declined the offered unit before moving in.'),
('AL-2026-00163', 'HA-2026-00427', 'HU-00057', '2026-06-18', 'CAN', NULL, '2026-06-25', 'Reservation cancelled after the household requested another location.'),
('AL-2026-00164', 'HA-2026-00439', 'HU-00101', '2026-05-25', 'END', '2026-06-13', '2026-08-12', 'Recorded occupancy ended after confirmed move-out.'),
('AL-2026-00165', 'HA-2026-00447', 'HU-00009', '2026-06-12', 'CAN', NULL, '2026-06-21', 'Household declined the offered unit before moving in.'),
('AL-2026-00166', 'HA-2026-00442', 'HU-00119', '2026-06-05', 'OCC', '2026-06-10', NULL, NULL),
('AL-2026-00167', 'HA-2026-00441', 'HU-00102', '2026-06-16', 'CAN', NULL, '2026-06-19', 'Reservation cancelled after the household requested another location.'),
('AL-2026-00168', 'HA-2026-00445', 'HU-00052', '2026-07-01', 'END', '2026-07-12', '2026-09-12', 'Recorded occupancy ended after confirmed move-out.'),
('AL-2026-00169', 'HA-2026-00450', 'HU-00124', '2026-07-05', 'OCC', '2026-07-22', NULL, NULL),
('AL-2026-00170', 'HA-2026-00460', 'HU-00106', '2026-07-04', 'OCC', '2026-07-17', NULL, NULL),
('AL-2026-00171', 'HA-2026-00468', 'HU-00037', '2026-07-22', 'OCC', '2026-07-29', NULL, NULL),
('AL-2026-00172', 'HA-2026-00470', 'HU-00104', '2026-07-31', 'OCC', '2026-08-17', NULL, NULL),
('AL-2026-00173', 'HA-2026-00461', 'HU-00107', '2026-07-10', 'OCC', '2026-07-19', NULL, NULL),
('AL-2026-00174', 'HA-2026-00480', 'HU-00081', '2026-07-24', 'END', '2026-08-02', '2026-10-17', 'Recorded occupancy ended after confirmed move-out.'),
('AL-2026-00175', 'HA-2026-00484', 'HU-00022', '2026-07-23', 'OCC', '2026-07-29', NULL, NULL),
('AL-2026-00176', 'HA-2026-00483', 'HU-00063', '2026-07-24', 'CAN', NULL, '2026-07-28', 'Reservation cancelled after the household requested another location.'),
('AL-2026-00177', 'HA-2026-00478', 'HU-00068', '2026-07-31', 'OCC', '2026-08-16', NULL, NULL),
('AL-2026-00178', 'HA-2026-00469', 'HU-00021', '2026-07-28', 'OCC', '2026-08-13', NULL, NULL),
('AL-2026-00179', 'HA-2026-00475', 'HU-00091', '2026-07-28', 'OCC', '2026-08-02', NULL, NULL),
('AL-2026-00180', 'HA-2026-00477', 'HU-00065', '2026-08-06', 'OCC', '2026-08-10', NULL, NULL),
('AL-2026-00181', 'HA-2026-00487', 'HU-00061', '2026-08-16', 'OCC', '2026-08-28', NULL, NULL),
('AL-2026-00182', 'HA-2026-00494', 'HU-00044', '2026-08-19', 'OCC', '2026-08-21', NULL, NULL),
('AL-2026-00183', 'HA-2026-00490', 'HU-00123', '2026-08-12', 'RSV', NULL, NULL, NULL),
('AL-2026-00184', 'HA-2026-00498', 'HU-00025', '2026-08-23', 'OCC', '2026-09-08', NULL, NULL),
('AL-2026-00185', 'HA-2026-00504', 'HU-00089', '2026-08-10', 'OCC', '2026-08-19', NULL, NULL),
('AL-2026-00186', 'HA-2026-00507', 'HU-00046', '2026-09-03', 'RSV', NULL, NULL, NULL),
('AL-2026-00187', 'HA-2026-00502', 'HU-00057', '2026-08-25', 'RSV', NULL, NULL, NULL),
('AL-2026-00188', 'HA-2026-00513', 'HU-00083', '2026-09-06', 'OCC', '2026-09-19', NULL, NULL),
('AL-2026-00189', 'HA-2026-00506', 'HU-00112', '2026-09-04', 'RSV', NULL, NULL, NULL),
('AL-2026-00190', 'HA-2026-00492', 'HU-00020', '2026-08-22', 'OCC', '2026-08-29', NULL, NULL),
('AL-2026-00191', 'HA-2026-00520', 'HU-00031', '2026-09-13', 'RSV', NULL, NULL, NULL),
('AL-2026-00192', 'HA-2026-00515', 'HU-00133', '2026-09-05', 'RSV', NULL, NULL, NULL),
('AL-2026-00193', 'HA-2026-00511', 'HU-00130', '2026-09-03', 'OCC', '2026-09-21', NULL, NULL),
('AL-2026-00194', 'HA-2026-00514', 'HU-00028', '2026-09-24', 'RSV', NULL, NULL, NULL),
('AL-2026-00195', 'HA-2026-00526', 'HU-00109', '2026-09-22', 'RSV', NULL, NULL, NULL),
('AL-2026-00196', 'HA-2026-00523', 'HU-00078', '2026-10-05', 'OCC', '2026-10-09', NULL, NULL),
('AL-2026-00197', 'HA-2026-00538', 'HU-00120', '2026-09-23', 'OCC', '2026-10-06', NULL, NULL),
('AL-2026-00198', 'HA-2026-00547', 'HU-00117', '2026-10-13', 'RSV', NULL, NULL, NULL),
('AL-2026-00199', 'HA-2026-00530', 'HU-00059', '2026-10-10', 'CAN', NULL, '2026-10-22', 'Household declined the offered unit before moving in.'),
('AL-2026-00200', 'HA-2026-00554', 'HU-00086', '2026-11-02', 'RSV', NULL, NULL, NULL);

INSERT INTO releases (rel_no, app_no, reldate, purpcode, reltype, remarks) VALUES
('RL-2025-000001', 'HA-2024-00001', '2025-02-08', 'SUP', 'Cash', NULL),
('RL-2024-000002', 'HA-2024-00001', '2024-12-25', 'SUP', 'InKind', NULL),
('RL-2024-000003', 'HA-2024-00002', '2024-12-08', 'SUP', 'InKind', NULL),
('RL-2025-000004', 'HA-2024-00003', '2025-01-06', 'SUP', 'InKind', NULL),
('RL-2025-000005', 'HA-2024-00004', '2025-02-05', 'SUP', 'Cash', NULL),
('RL-2025-000006', 'HA-2024-00007', '2025-01-03', 'SUP', 'Cash', NULL),
('RL-2024-000007', 'HA-2024-00007', '2024-12-30', 'HSP', 'Cash', NULL),
('RL-2025-000008', 'HA-2024-00007', '2025-02-25', 'SUP', 'Cash', NULL),
('RL-2025-000009', 'HA-2024-00009', '2025-01-26', 'SUP', 'InKind', NULL),
('RL-2025-000010', 'HA-2024-00009', '2025-04-22', 'SUP', 'Cash', NULL),
('RL-2024-000011', 'HA-2024-00010', '2024-12-15', 'SUP', 'Cash', 'Release completed during the scheduled program distribution.'),
('RL-2025-000012', 'HA-2024-00015', '2025-01-06', 'SUP', 'InKind', NULL),
('RL-2025-000013', 'HA-2024-00017', '2025-02-15', 'SUP', 'Cash', NULL),
('RL-2025-000014', 'HA-2024-00018', '2025-03-19', 'SUP', 'Cash', NULL),
('RL-2025-000015', 'HA-2024-00018', '2025-01-26', 'HSP', 'InKind', NULL),
('RL-2025-000016', 'HA-2024-00018', '2025-04-22', 'HSP', 'InKind', NULL),
('RL-2025-000017', 'HA-2024-00019', '2025-01-15', 'HSP', 'Cash', NULL),
('RL-2025-000018', 'HA-2024-00020', '2025-02-27', 'HSP', 'Cash', NULL),
('RL-2025-000019', 'HA-2024-00020', '2025-03-21', 'HSP', 'InKind', NULL),
('RL-2025-000020', 'HA-2024-00022', '2025-03-04', 'SUP', 'Cash', NULL),
('RL-2024-000021', 'HA-2024-00023', '2024-12-26', 'SUP', 'InKind', NULL),
('RL-2025-000022', 'HA-2024-00023', '2025-03-22', 'SUP', 'InKind', NULL),
('RL-2024-000023', 'HA-2024-00024', '2024-12-31', 'HSP', 'Cash', NULL),
('RL-2025-000024', 'HA-2024-00025', '2025-03-11', 'HSP', 'InKind', 'Receipt acknowledged by the registered household representative.'),
('RL-2024-000025', 'HA-2024-00026', '2024-12-15', 'SUP', 'Cash', NULL),
('RL-2025-000026', 'HA-2024-00026', '2025-01-03', 'SUP', 'InKind', NULL),
('RL-2025-000027', 'HA-2024-00027', '2025-03-19', 'HSP', 'Cash', NULL),
('RL-2025-000028', 'HA-2024-00030', '2025-02-04', 'HSP', 'InKind', NULL),
('RL-2025-000029', 'HA-2024-00032', '2025-04-11', 'HSP', 'Cash', NULL),
('RL-2025-000030', 'HA-2024-00034', '2025-01-05', 'SUP', 'Cash', NULL),
('RL-2025-000031', 'HA-2024-00034', '2025-02-13', 'SUP', 'Cash', NULL),
('RL-2025-000032', 'HA-2024-00034', '2025-04-14', 'HSP', 'InKind', NULL),
('RL-2025-000033', 'HA-2024-00034', '2025-04-10', 'SUP', 'InKind', NULL),
('RL-2025-000034', 'HA-2024-00038', '2025-01-24', 'SUP', 'Cash', NULL),
('RL-2025-000035', 'HA-2024-00038', '2025-03-25', 'SUP', 'Cash', NULL),
('RL-2025-000036', 'HA-2024-00039', '2025-01-19', 'HSP', 'Cash', NULL),
('RL-2025-000037', 'HA-2024-00041', '2025-02-24', 'HSP', 'Cash', NULL),
('RL-2025-000038', 'HA-2024-00041', '2025-04-27', 'HSP', 'Cash', NULL),
('RL-2025-000039', 'HA-2024-00043', '2025-02-02', 'HSP', 'Cash', NULL),
('RL-2025-000040', 'HA-2024-00043', '2025-05-12', 'SUP', 'InKind', 'Receipt acknowledged by the registered household representative.'),
('RL-2025-000041', 'HA-2024-00046', '2025-03-01', 'SUP', 'InKind', NULL),
('RL-2025-000042', 'HA-2024-00046', '2025-04-02', 'SUP', 'InKind', NULL),
('RL-2025-000043', 'HA-2024-00047', '2025-03-15', 'SUP', 'InKind', NULL),
('RL-2025-000044', 'HA-2024-00049', '2025-01-23', 'HSP', 'Cash', NULL),
('RL-2025-000045', 'HA-2024-00052', '2025-04-06', 'SUP', 'InKind', NULL),
('RL-2025-000046', 'HA-2024-00052', '2025-03-31', 'HSP', 'InKind', NULL),
('RL-2025-000047', 'HA-2025-00053', '2025-04-13', 'HSP', 'Cash', NULL),
('RL-2025-000048', 'HA-2025-00053', '2025-02-22', 'SUP', 'Cash', NULL),
('RL-2025-000049', 'HA-2025-00054', '2025-04-03', 'HSP', 'Cash', NULL),
('RL-2025-000050', 'HA-2025-00054', '2025-04-10', 'HSP', 'Cash', NULL),
('RL-2025-000051', 'HA-2025-00057', '2025-03-03', 'HSP', 'Cash', NULL),
('RL-2025-000052', 'HA-2025-00058', '2025-02-23', 'SUP', 'Cash', NULL),
('RL-2025-000053', 'HA-2025-00058', '2025-03-16', 'HSP', 'Cash', NULL),
('RL-2025-000054', 'HA-2025-00059', '2025-03-22', 'SUP', 'Cash', NULL),
('RL-2025-000055', 'HA-2025-00061', '2025-04-24', 'SUP', 'Cash', NULL),
('RL-2025-000056', 'HA-2025-00064', '2025-03-09', 'SUP', 'InKind', NULL),
('RL-2025-000057', 'HA-2025-00064', '2025-05-05', 'SUP', 'InKind', NULL),
('RL-2025-000058', 'HA-2025-00064', '2025-06-09', 'HSP', 'Cash', 'Release completed during the scheduled program distribution.'),
('RL-2025-000059', 'HA-2025-00064', '2025-05-05', 'SUP', 'Cash', NULL),
('RL-2025-000060', 'HA-2025-00065', '2025-03-23', 'SUP', 'InKind', NULL),
('RL-2025-000061', 'HA-2025-00065', '2025-02-19', 'SUP', 'InKind', NULL),
('RL-2025-000062', 'HA-2025-00066', '2025-02-04', 'HSP', 'Cash', NULL),
('RL-2025-000063', 'HA-2025-00066', '2025-03-27', 'SUP', 'InKind', NULL),
('RL-2025-000064', 'HA-2025-00066', '2025-02-27', 'SUP', 'Cash', NULL),
('RL-2025-000065', 'HA-2025-00067', '2025-03-19', 'SUP', 'InKind', NULL),
('RL-2025-000066', 'HA-2025-00068', '2025-03-09', 'HSP', 'InKind', NULL),
('RL-2025-000067', 'HA-2025-00069', '2025-02-09', 'HSP', 'Cash', NULL),
('RL-2025-000068', 'HA-2025-00069', '2025-03-07', 'HSP', 'Cash', NULL),
('RL-2025-000069', 'HA-2025-00070', '2025-03-05', 'SUP', 'Cash', 'Receipt acknowledged by the registered household representative.'),
('RL-2025-000070', 'HA-2025-00071', '2025-04-29', 'HSP', 'Cash', NULL),
('RL-2025-000071', 'HA-2025-00072', '2025-03-11', 'SUP', 'Cash', 'Supporting acknowledgment filed with the application record.'),
('RL-2025-000072', 'HA-2025-00074', '2025-03-18', 'SUP', 'Cash', NULL),
('RL-2025-000073', 'HA-2025-00074', '2025-04-08', 'SUP', 'Cash', 'Supporting acknowledgment filed with the application record.'),
('RL-2025-000074', 'HA-2025-00076', '2025-04-30', 'SUP', 'Cash', NULL),
('RL-2025-000075', 'HA-2025-00076', '2025-03-28', 'HSP', 'InKind', NULL),
('RL-2025-000076', 'HA-2025-00077', '2025-05-14', 'SUP', 'Cash', 'Release completed during the scheduled program distribution.'),
('RL-2025-000077', 'HA-2025-00078', '2025-04-16', 'SUP', 'InKind', NULL),
('RL-2025-000078', 'HA-2025-00078', '2025-05-27', 'SUP', 'Cash', NULL),
('RL-2025-000079', 'HA-2025-00079', '2025-04-13', 'HSP', 'Cash', NULL),
('RL-2025-000080', 'HA-2025-00079', '2025-03-17', 'HSP', 'InKind', NULL),
('RL-2025-000081', 'HA-2025-00080', '2025-04-26', 'SUP', 'InKind', NULL),
('RL-2025-000082', 'HA-2025-00080', '2025-06-21', 'HSP', 'InKind', NULL),
('RL-2025-000083', 'HA-2025-00082', '2025-05-05', 'SUP', 'Cash', NULL),
('RL-2025-000084', 'HA-2025-00082', '2025-04-29', 'HSP', 'Cash', NULL),
('RL-2025-000085', 'HA-2025-00084', '2025-06-27', 'HSP', 'InKind', NULL),
('RL-2025-000086', 'HA-2025-00085', '2025-03-26', 'SUP', 'InKind', NULL),
('RL-2025-000087', 'HA-2025-00085', '2025-06-24', 'SUP', 'InKind', NULL),
('RL-2025-000088', 'HA-2025-00086', '2025-04-20', 'SUP', 'InKind', NULL),
('RL-2025-000089', 'HA-2025-00086', '2025-04-18', 'HSP', 'Cash', NULL),
('RL-2025-000090', 'HA-2025-00087', '2025-05-16', 'HSP', 'InKind', NULL),
('RL-2025-000091', 'HA-2025-00087', '2025-05-30', 'SUP', 'Cash', 'Receipt acknowledged by the registered household representative.'),
('RL-2025-000092', 'HA-2025-00088', '2025-04-09', 'SUP', 'Cash', NULL),
('RL-2025-000093', 'HA-2025-00088', '2025-06-03', 'SUP', 'Cash', NULL),
('RL-2025-000094', 'HA-2025-00088', '2025-06-25', 'SUP', 'Cash', NULL),
('RL-2025-000095', 'HA-2025-00090', '2025-05-15', 'HSP', 'Cash', NULL),
('RL-2025-000096', 'HA-2025-00090', '2025-05-05', 'HSP', 'Cash', NULL),
('RL-2025-000097', 'HA-2025-00091', '2025-03-23', 'SUP', 'InKind', NULL),
('RL-2025-000098', 'HA-2025-00092', '2025-04-13', 'SUP', 'Cash', NULL),
('RL-2025-000099', 'HA-2025-00092', '2025-06-09', 'SUP', 'InKind', NULL),
('RL-2025-000100', 'HA-2025-00092', '2025-07-14', 'HSP', 'InKind', 'Receipt acknowledged by the registered household representative.');

INSERT INTO releases (rel_no, app_no, reldate, purpcode, reltype, remarks) VALUES
('RL-2025-000101', 'HA-2025-00093', '2025-07-11', 'SUP', 'Cash', NULL),
('RL-2025-000102', 'HA-2025-00093', '2025-06-19', 'SUP', 'InKind', 'Receipt acknowledged by the registered household representative.'),
('RL-2025-000103', 'HA-2025-00094', '2025-05-10', 'SUP', 'Cash', NULL),
('RL-2025-000104', 'HA-2025-00095', '2025-04-14', 'HSP', 'Cash', NULL),
('RL-2025-000105', 'HA-2025-00095', '2025-05-29', 'SUP', 'Cash', NULL),
('RL-2025-000106', 'HA-2025-00097', '2025-05-20', 'SUP', 'Cash', NULL),
('RL-2025-000107', 'HA-2025-00098', '2025-06-18', 'SUP', 'Cash', NULL),
('RL-2025-000108', 'HA-2025-00098', '2025-06-03', 'HSP', 'InKind', NULL),
('RL-2025-000109', 'HA-2025-00098', '2025-06-21', 'HSP', 'InKind', NULL),
('RL-2025-000110', 'HA-2025-00102', '2025-03-23', 'SUP', 'InKind', NULL),
('RL-2025-000111', 'HA-2025-00103', '2025-06-08', 'HSP', 'Cash', NULL),
('RL-2025-000112', 'HA-2025-00103', '2025-05-19', 'HSP', 'Cash', NULL),
('RL-2025-000113', 'HA-2025-00103', '2025-07-05', 'HSP', 'Cash', NULL),
('RL-2025-000114', 'HA-2025-00104', '2025-05-22', 'HSP', 'Cash', NULL),
('RL-2025-000115', 'HA-2025-00106', '2025-05-25', 'SUP', 'InKind', NULL),
('RL-2025-000116', 'HA-2025-00106', '2025-05-30', 'HSP', 'Cash', 'Supporting acknowledgment filed with the application record.'),
('RL-2025-000117', 'HA-2025-00107', '2025-06-21', 'HSP', 'Cash', NULL),
('RL-2025-000118', 'HA-2025-00107', '2025-05-12', 'HSP', 'Cash', 'Receipt acknowledged by the registered household representative.'),
('RL-2025-000119', 'HA-2025-00108', '2025-05-15', 'SUP', 'Cash', NULL),
('RL-2025-000120', 'HA-2025-00110', '2025-07-22', 'HSP', 'InKind', NULL),
('RL-2025-000121', 'HA-2025-00110', '2025-08-09', 'HSP', 'Cash', NULL),
('RL-2025-000122', 'HA-2025-00111', '2025-06-10', 'SUP', 'Cash', NULL),
('RL-2025-000123', 'HA-2025-00111', '2025-07-04', 'SUP', 'InKind', NULL),
('RL-2025-000124', 'HA-2025-00112', '2025-07-01', 'HSP', 'Cash', NULL),
('RL-2025-000125', 'HA-2025-00113', '2025-06-13', 'HSP', 'Cash', NULL),
('RL-2025-000126', 'HA-2025-00115', '2025-05-25', 'SUP', 'Cash', NULL),
('RL-2025-000127', 'HA-2025-00115', '2025-06-13', 'HSP', 'Cash', 'Supporting acknowledgment filed with the application record.'),
('RL-2025-000128', 'HA-2025-00119', '2025-06-19', 'SUP', 'Cash', 'Supporting acknowledgment filed with the application record.'),
('RL-2025-000129', 'HA-2025-00119', '2025-06-09', 'HSP', 'Cash', NULL),
('RL-2025-000130', 'HA-2025-00121', '2025-07-09', 'SUP', 'InKind', NULL),
('RL-2025-000131', 'HA-2025-00121', '2025-05-10', 'SUP', 'InKind', NULL),
('RL-2025-000132', 'HA-2025-00125', '2025-06-24', 'HSP', 'Cash', NULL),
('RL-2025-000133', 'HA-2025-00125', '2025-06-09', 'SUP', 'Cash', NULL),
('RL-2025-000134', 'HA-2025-00126', '2025-06-27', 'HSP', 'InKind', NULL),
('RL-2025-000135', 'HA-2025-00126', '2025-06-26', 'HSP', 'InKind', NULL),
('RL-2025-000136', 'HA-2025-00127', '2025-07-02', 'HSP', 'Cash', NULL),
('RL-2025-000137', 'HA-2025-00128', '2025-05-07', 'SUP', 'InKind', 'Supporting acknowledgment filed with the application record.'),
('RL-2025-000138', 'HA-2025-00129', '2025-06-18', 'HSP', 'Cash', NULL),
('RL-2025-000139', 'HA-2025-00129', '2025-06-12', 'SUP', 'Cash', NULL),
('RL-2025-000140', 'HA-2025-00130', '2025-05-19', 'SUP', 'Cash', NULL),
('RL-2025-000141', 'HA-2025-00131', '2025-05-12', 'HSP', 'InKind', NULL),
('RL-2025-000142', 'HA-2025-00131', '2025-08-01', 'SUP', 'InKind', NULL),
('RL-2025-000143', 'HA-2025-00132', '2025-05-01', 'HSP', 'Cash', NULL),
('RL-2025-000144', 'HA-2025-00135', '2025-05-21', 'HSP', 'Cash', NULL),
('RL-2025-000145', 'HA-2025-00136', '2025-05-08', 'SUP', 'InKind', NULL),
('RL-2025-000146', 'HA-2025-00136', '2025-08-02', 'HSP', 'Cash', NULL),
('RL-2025-000147', 'HA-2025-00139', '2025-06-25', 'SUP', 'InKind', 'Receipt acknowledged by the registered household representative.'),
('RL-2025-000148', 'HA-2025-00139', '2025-06-17', 'SUP', 'InKind', NULL),
('RL-2025-000149', 'HA-2025-00139', '2025-09-25', 'SUP', 'InKind', NULL),
('RL-2025-000150', 'HA-2025-00140', '2025-08-07', 'SUP', 'InKind', NULL),
('RL-2025-000151', 'HA-2025-00142', '2025-07-07', 'HSP', 'Cash', NULL),
('RL-2025-000152', 'HA-2025-00142', '2025-06-08', 'HSP', 'Cash', NULL),
('RL-2025-000153', 'HA-2025-00142', '2025-06-24', 'SUP', 'InKind', NULL),
('RL-2025-000154', 'HA-2025-00143', '2025-09-07', 'SUP', 'InKind', NULL),
('RL-2025-000155', 'HA-2025-00144', '2025-06-21', 'HSP', 'Cash', NULL),
('RL-2025-000156', 'HA-2025-00145', '2025-09-28', 'HSP', 'Cash', NULL),
('RL-2025-000157', 'HA-2025-00146', '2025-06-19', 'HSP', 'InKind', NULL),
('RL-2025-000158', 'HA-2025-00147', '2025-05-30', 'HSP', 'Cash', 'Receipt acknowledged by the registered household representative.'),
('RL-2025-000159', 'HA-2025-00150', '2025-07-01', 'HSP', 'InKind', NULL),
('RL-2025-000160', 'HA-2025-00151', '2025-08-22', 'SUP', 'InKind', NULL),
('RL-2025-000161', 'HA-2025-00151', '2025-09-12', 'SUP', 'Cash', NULL),
('RL-2025-000162', 'HA-2025-00152', '2025-08-16', 'HSP', 'InKind', NULL),
('RL-2025-000163', 'HA-2025-00153', '2025-07-16', 'HSP', 'Cash', NULL),
('RL-2025-000164', 'HA-2025-00153', '2025-07-16', 'HSP', 'InKind', NULL),
('RL-2025-000165', 'HA-2025-00154', '2025-06-17', 'HSP', 'Cash', NULL),
('RL-2025-000166', 'HA-2025-00154', '2025-06-25', 'HSP', 'Cash', NULL),
('RL-2025-000167', 'HA-2025-00155', '2025-08-15', 'HSP', 'Cash', NULL),
('RL-2025-000168', 'HA-2025-00155', '2025-10-08', 'HSP', 'Cash', NULL),
('RL-2025-000169', 'HA-2025-00155', '2025-10-08', 'SUP', 'InKind', NULL),
('RL-2025-000170', 'HA-2025-00157', '2025-08-23', 'HSP', 'InKind', NULL),
('RL-2025-000171', 'HA-2025-00157', '2025-06-25', 'SUP', 'InKind', NULL),
('RL-2025-000172', 'HA-2025-00159', '2025-08-10', 'SUP', 'InKind', NULL),
('RL-2025-000173', 'HA-2025-00161', '2025-06-15', 'HSP', 'InKind', NULL),
('RL-2025-000174', 'HA-2025-00163', '2025-06-25', 'HSP', 'Cash', NULL),
('RL-2025-000175', 'HA-2025-00163', '2025-07-26', 'SUP', 'Cash', NULL),
('RL-2025-000176', 'HA-2025-00164', '2025-09-02', 'HSP', 'Cash', NULL),
('RL-2025-000177', 'HA-2025-00164', '2025-08-16', 'HSP', 'Cash', NULL),
('RL-2025-000178', 'HA-2025-00165', '2025-06-25', 'SUP', 'InKind', NULL),
('RL-2025-000179', 'HA-2025-00165', '2025-08-04', 'SUP', 'Cash', NULL),
('RL-2025-000180', 'HA-2025-00165', '2025-09-03', 'SUP', 'InKind', NULL),
('RL-2025-000181', 'HA-2025-00166', '2025-07-22', 'HSP', 'Cash', NULL),
('RL-2025-000182', 'HA-2025-00166', '2025-07-14', 'HSP', 'InKind', NULL),
('RL-2025-000183', 'HA-2025-00166', '2025-08-23', 'HSP', 'InKind', 'Supporting acknowledgment filed with the application record.'),
('RL-2025-000184', 'HA-2025-00166', '2025-09-21', 'HSP', 'Cash', NULL),
('RL-2025-000185', 'HA-2025-00168', '2025-07-14', 'HSP', 'Cash', NULL),
('RL-2025-000186', 'HA-2025-00169', '2025-07-14', 'HSP', 'Cash', NULL),
('RL-2025-000187', 'HA-2025-00169', '2025-08-09', 'HSP', 'Cash', NULL),
('RL-2025-000188', 'HA-2025-00173', '2025-09-13', 'HSP', 'Cash', NULL),
('RL-2025-000189', 'HA-2025-00173', '2025-07-21', 'HSP', 'Cash', NULL),
('RL-2025-000190', 'HA-2025-00174', '2025-07-25', 'SUP', 'Cash', 'Receipt acknowledged by the registered household representative.'),
('RL-2025-000191', 'HA-2025-00175', '2025-07-28', 'SUP', 'Cash', NULL),
('RL-2025-000192', 'HA-2025-00175', '2025-10-02', 'HSP', 'Cash', NULL),
('RL-2025-000193', 'HA-2025-00175', '2025-08-27', 'SUP', 'InKind', NULL),
('RL-2025-000194', 'HA-2025-00176', '2025-09-06', 'HSP', 'InKind', 'Release completed during the scheduled program distribution.'),
('RL-2025-000195', 'HA-2025-00176', '2025-09-18', 'HSP', 'Cash', NULL),
('RL-2025-000196', 'HA-2025-00178', '2025-07-10', 'HSP', 'Cash', NULL),
('RL-2025-000197', 'HA-2025-00179', '2025-07-21', 'HSP', 'Cash', 'Receipt acknowledged by the registered household representative.'),
('RL-2025-000198', 'HA-2025-00181', '2025-08-27', 'HSP', 'Cash', NULL),
('RL-2025-000199', 'HA-2025-00182', '2025-08-14', 'SUP', 'Cash', NULL),
('RL-2025-000200', 'HA-2025-00183', '2025-07-17', 'HSP', 'InKind', NULL);

INSERT INTO releases (rel_no, app_no, reldate, purpcode, reltype, remarks) VALUES
('RL-2025-000201', 'HA-2025-00183', '2025-10-03', 'HSP', 'InKind', NULL),
('RL-2025-000202', 'HA-2025-00184', '2025-10-06', 'SUP', 'Cash', NULL),
('RL-2025-000203', 'HA-2025-00185', '2025-08-06', 'SUP', 'Cash', NULL),
('RL-2025-000204', 'HA-2025-00188', '2025-10-06', 'SUP', 'Cash', NULL),
('RL-2025-000205', 'HA-2025-00188', '2025-08-16', 'HSP', 'Cash', 'Supporting acknowledgment filed with the application record.'),
('RL-2025-000206', 'HA-2025-00190', '2025-07-05', 'SUP', 'InKind', NULL),
('RL-2025-000207', 'HA-2025-00190', '2025-09-10', 'SUP', 'InKind', NULL),
('RL-2025-000208', 'HA-2025-00192', '2025-09-17', 'SUP', 'InKind', NULL),
('RL-2025-000209', 'HA-2025-00192', '2025-07-29', 'SUP', 'InKind', NULL),
('RL-2025-000210', 'HA-2025-00196', '2025-09-20', 'SUP', 'Cash', 'Supporting acknowledgment filed with the application record.'),
('RL-2025-000211', 'HA-2025-00196', '2025-10-01', 'SUP', 'InKind', NULL),
('RL-2025-000212', 'HA-2025-00197', '2025-08-24', 'HSP', 'Cash', 'Supporting acknowledgment filed with the application record.'),
('RL-2025-000213', 'HA-2025-00197', '2025-10-19', 'HSP', 'Cash', NULL),
('RL-2025-000214', 'HA-2025-00200', '2025-08-04', 'HSP', 'Cash', NULL),
('RL-2025-000215', 'HA-2025-00200', '2025-10-06', 'HSP', 'InKind', NULL),
('RL-2025-000216', 'HA-2025-00200', '2025-10-11', 'HSP', 'Cash', NULL),
('RL-2025-000217', 'HA-2025-00201', '2025-10-09', 'HSP', 'Cash', NULL),
('RL-2025-000218', 'HA-2025-00203', '2025-08-18', 'HSP', 'Cash', 'Receipt acknowledged by the registered household representative.'),
('RL-2025-000219', 'HA-2025-00203', '2025-09-21', 'HSP', 'Cash', NULL),
('RL-2025-000220', 'HA-2025-00203', '2025-10-24', 'SUP', 'InKind', NULL),
('RL-2025-000221', 'HA-2025-00204', '2025-10-16', 'HSP', 'InKind', NULL),
('RL-2025-000222', 'HA-2025-00204', '2025-10-16', 'HSP', 'InKind', NULL),
('RL-2025-000223', 'HA-2025-00206', '2025-08-26', 'HSP', 'Cash', 'Supporting acknowledgment filed with the application record.'),
('RL-2025-000224', 'HA-2025-00207', '2025-09-14', 'SUP', 'InKind', NULL),
('RL-2025-000225', 'HA-2025-00208', '2025-09-22', 'HSP', 'Cash', NULL),
('RL-2025-000226', 'HA-2025-00209', '2025-11-24', 'SUP', 'InKind', NULL),
('RL-2025-000227', 'HA-2025-00209', '2025-11-03', 'HSP', 'InKind', NULL),
('RL-2025-000228', 'HA-2025-00209', '2025-10-27', 'SUP', 'Cash', NULL),
('RL-2025-000229', 'HA-2025-00209', '2025-11-12', 'SUP', 'Cash', NULL),
('RL-2025-000230', 'HA-2025-00210', '2025-10-26', 'SUP', 'Cash', NULL),
('RL-2025-000231', 'HA-2025-00210', '2025-09-17', 'SUP', 'Cash', NULL),
('RL-2025-000232', 'HA-2025-00212', '2025-09-27', 'SUP', 'Cash', NULL),
('RL-2025-000233', 'HA-2025-00213', '2025-10-09', 'SUP', 'InKind', NULL),
('RL-2025-000234', 'HA-2025-00214', '2025-08-25', 'SUP', 'InKind', NULL),
('RL-2025-000235', 'HA-2025-00216', '2025-09-15', 'SUP', 'Cash', NULL),
('RL-2025-000236', 'HA-2025-00216', '2025-10-31', 'SUP', 'Cash', 'Receipt acknowledged by the registered household representative.'),
('RL-2025-000237', 'HA-2025-00217', '2025-11-11', 'HSP', 'InKind', NULL),
('RL-2025-000238', 'HA-2025-00218', '2025-08-19', 'SUP', 'Cash', NULL),
('RL-2025-000239', 'HA-2025-00218', '2025-10-11', 'SUP', 'InKind', NULL),
('RL-2025-000240', 'HA-2025-00218', '2025-11-12', 'SUP', 'Cash', 'Supporting acknowledgment filed with the application record.'),
('RL-2025-000241', 'HA-2025-00220', '2025-08-20', 'HSP', 'InKind', NULL),
('RL-2025-000242', 'HA-2025-00221', '2025-09-10', 'SUP', 'Cash', NULL),
('RL-2025-000243', 'HA-2025-00221', '2025-11-17', 'SUP', 'InKind', NULL),
('RL-2025-000244', 'HA-2025-00222', '2025-10-28', 'SUP', 'InKind', 'Release completed during the scheduled program distribution.'),
('RL-2025-000245', 'HA-2025-00222', '2025-11-04', 'HSP', 'Cash', NULL),
('RL-2025-000246', 'HA-2025-00222', '2025-11-17', 'SUP', 'InKind', NULL),
('RL-2025-000247', 'HA-2025-00224', '2025-10-07', 'HSP', 'Cash', NULL),
('RL-2025-000248', 'HA-2025-00224', '2025-11-27', 'HSP', 'InKind', NULL),
('RL-2025-000249', 'HA-2025-00224', '2025-12-25', 'HSP', 'Cash', 'Release completed during the scheduled program distribution.'),
('RL-2025-000250', 'HA-2025-00224', '2025-11-18', 'HSP', 'InKind', NULL),
('RL-2025-000251', 'HA-2025-00225', '2025-09-12', 'HSP', 'Cash', NULL),
('RL-2025-000252', 'HA-2025-00225', '2025-10-07', 'SUP', 'InKind', NULL),
('RL-2025-000253', 'HA-2025-00226', '2025-10-07', 'HSP', 'InKind', 'Release completed during the scheduled program distribution.'),
('RL-2025-000254', 'HA-2025-00227', '2025-09-20', 'SUP', 'InKind', NULL),
('RL-2025-000255', 'HA-2025-00229', '2025-11-06', 'HSP', 'InKind', NULL),
('RL-2025-000256', 'HA-2025-00229', '2025-11-29', 'SUP', 'Cash', NULL),
('RL-2025-000257', 'HA-2025-00229', '2025-11-27', 'HSP', 'Cash', NULL),
('RL-2025-000258', 'HA-2025-00230', '2025-09-26', 'SUP', 'InKind', NULL),
('RL-2025-000259', 'HA-2025-00233', '2025-11-24', 'SUP', 'Cash', NULL),
('RL-2025-000260', 'HA-2025-00234', '2025-10-20', 'HSP', 'InKind', NULL),
('RL-2025-000261', 'HA-2025-00234', '2025-12-09', 'SUP', 'Cash', NULL),
('RL-2025-000262', 'HA-2025-00235', '2025-11-02', 'HSP', 'InKind', NULL),
('RL-2025-000263', 'HA-2025-00237', '2025-11-12', 'HSP', 'InKind', NULL),
('RL-2025-000264', 'HA-2025-00238', '2025-10-21', 'HSP', 'Cash', NULL),
('RL-2025-000265', 'HA-2025-00238', '2025-10-12', 'HSP', 'InKind', NULL),
('RL-2025-000266', 'HA-2025-00238', '2025-12-21', 'HSP', 'Cash', NULL),
('RL-2025-000267', 'HA-2025-00240', '2025-10-03', 'HSP', 'Cash', NULL),
('RL-2025-000268', 'HA-2025-00240', '2025-11-24', 'HSP', 'Cash', NULL),
('RL-2025-000269', 'HA-2025-00241', '2025-10-08', 'SUP', 'InKind', NULL),
('RL-2025-000270', 'HA-2025-00243', '2025-12-08', 'HSP', 'InKind', NULL),
('RL-2025-000271', 'HA-2025-00245', '2025-11-13', 'HSP', 'InKind', NULL),
('RL-2025-000272', 'HA-2025-00245', '2025-10-20', 'HSP', 'InKind', NULL),
('RL-2025-000273', 'HA-2025-00246', '2025-11-13', 'SUP', 'InKind', NULL),
('RL-2025-000274', 'HA-2025-00246', '2025-10-20', 'HSP', 'InKind', NULL),
('RL-2025-000275', 'HA-2025-00246', '2025-10-19', 'HSP', 'InKind', NULL),
('RL-2026-000276', 'HA-2025-00246', '2026-01-14', 'HSP', 'InKind', NULL),
('RL-2025-000277', 'HA-2025-00247', '2025-11-18', 'SUP', 'InKind', NULL),
('RL-2025-000278', 'HA-2025-00247', '2025-11-09', 'HSP', 'InKind', NULL),
('RL-2025-000279', 'HA-2025-00247', '2025-10-24', 'SUP', 'InKind', NULL),
('RL-2025-000280', 'HA-2025-00249', '2025-11-11', 'SUP', 'Cash', NULL),
('RL-2025-000281', 'HA-2025-00250', '2025-09-21', 'HSP', 'Cash', NULL),
('RL-2025-000282', 'HA-2025-00251', '2025-11-06', 'HSP', 'InKind', NULL),
('RL-2025-000283', 'HA-2025-00251', '2025-11-20', 'SUP', 'InKind', NULL),
('RL-2025-000284', 'HA-2025-00256', '2025-10-03', 'HSP', 'InKind', NULL),
('RL-2025-000285', 'HA-2025-00257', '2025-10-27', 'HSP', 'InKind', NULL),
('RL-2025-000286', 'HA-2025-00258', '2025-12-07', 'SUP', 'Cash', NULL),
('RL-2025-000287', 'HA-2025-00259', '2025-11-29', 'SUP', 'InKind', NULL),
('RL-2025-000288', 'HA-2025-00259', '2025-12-22', 'HSP', 'Cash', NULL),
('RL-2026-000289', 'HA-2025-00259', '2026-01-29', 'HSP', 'Cash', NULL),
('RL-2025-000290', 'HA-2025-00261', '2025-10-31', 'SUP', 'Cash', NULL),
('RL-2025-000291', 'HA-2025-00262', '2025-11-07', 'HSP', 'InKind', NULL),
('RL-2025-000292', 'HA-2025-00262', '2025-11-02', 'HSP', 'Cash', NULL),
('RL-2025-000293', 'HA-2025-00263', '2025-10-01', 'SUP', 'InKind', NULL),
('RL-2025-000294', 'HA-2025-00263', '2025-10-04', 'HSP', 'InKind', NULL),
('RL-2025-000295', 'HA-2025-00263', '2025-12-15', 'SUP', 'Cash', NULL),
('RL-2025-000296', 'HA-2025-00264', '2025-12-16', 'HSP', 'Cash', NULL),
('RL-2026-000297', 'HA-2025-00264', '2026-01-06', 'SUP', 'Cash', NULL),
('RL-2025-000298', 'HA-2025-00266', '2025-12-15', 'SUP', 'Cash', NULL),
('RL-2025-000299', 'HA-2025-00266', '2025-11-29', 'HSP', 'Cash', NULL),
('RL-2025-000300', 'HA-2025-00266', '2025-12-05', 'HSP', 'Cash', NULL);

INSERT INTO releases (rel_no, app_no, reldate, purpcode, reltype, remarks) VALUES
('RL-2025-000301', 'HA-2025-00267', '2025-12-17', 'SUP', 'Cash', NULL),
('RL-2025-000302', 'HA-2025-00267', '2025-10-16', 'SUP', 'Cash', 'Receipt acknowledged by the registered household representative.'),
('RL-2025-000303', 'HA-2025-00269', '2025-12-25', 'HSP', 'Cash', 'Release completed during the scheduled program distribution.'),
('RL-2025-000304', 'HA-2025-00269', '2025-12-20', 'SUP', 'Cash', NULL),
('RL-2025-000305', 'HA-2025-00270', '2025-10-13', 'SUP', 'InKind', NULL),
('RL-2025-000306', 'HA-2025-00270', '2025-11-03', 'SUP', 'Cash', NULL),
('RL-2025-000307', 'HA-2025-00272', '2025-12-11', 'SUP', 'InKind', NULL),
('RL-2025-000308', 'HA-2025-00272', '2025-12-27', 'HSP', 'InKind', NULL),
('RL-2025-000309', 'HA-2025-00275', '2025-11-17', 'HSP', 'Cash', NULL),
('RL-2025-000310', 'HA-2025-00276', '2025-10-04', 'SUP', 'Cash', NULL),
('RL-2025-000311', 'HA-2025-00276', '2025-10-17', 'HSP', 'Cash', NULL),
('RL-2025-000312', 'HA-2025-00278', '2025-12-18', 'HSP', 'Cash', 'Supporting acknowledgment filed with the application record.'),
('RL-2025-000313', 'HA-2025-00281', '2025-11-06', 'SUP', 'InKind', NULL),
('RL-2025-000314', 'HA-2025-00281', '2025-12-28', 'SUP', 'Cash', NULL),
('RL-2025-000315', 'HA-2025-00281', '2025-11-11', 'SUP', 'Cash', NULL),
('RL-2025-000316', 'HA-2025-00282', '2025-11-08', 'SUP', 'InKind', NULL),
('RL-2025-000317', 'HA-2025-00283', '2025-11-01', 'HSP', 'InKind', NULL),
('RL-2025-000318', 'HA-2025-00285', '2025-12-22', 'HSP', 'InKind', NULL),
('RL-2025-000319', 'HA-2025-00285', '2025-12-30', 'HSP', 'InKind', NULL),
('RL-2025-000320', 'HA-2025-00286', '2025-12-22', 'HSP', 'Cash', NULL),
('RL-2025-000321', 'HA-2025-00286', '2025-12-24', 'HSP', 'Cash', NULL),
('RL-2025-000322', 'HA-2025-00286', '2025-12-19', 'HSP', 'Cash', NULL),
('RL-2025-000323', 'HA-2025-00286', '2025-11-26', 'HSP', 'Cash', NULL),
('RL-2025-000324', 'HA-2025-00287', '2025-12-14', 'SUP', 'InKind', NULL),
('RL-2026-000325', 'HA-2025-00287', '2026-01-06', 'HSP', 'Cash', 'Supporting acknowledgment filed with the application record.'),
('RL-2026-000326', 'HA-2025-00287', '2026-01-04', 'SUP', 'Cash', NULL),
('RL-2025-000327', 'HA-2025-00289', '2025-12-03', 'HSP', 'Cash', NULL),
('RL-2026-000328', 'HA-2025-00289', '2026-02-06', 'SUP', 'Cash', NULL),
('RL-2025-000329', 'HA-2025-00290', '2025-10-25', 'SUP', 'Cash', NULL),
('RL-2026-000330', 'HA-2025-00290', '2026-01-10', 'HSP', 'Cash', NULL),
('RL-2025-000331', 'HA-2025-00292', '2025-12-28', 'HSP', 'InKind', 'Supporting acknowledgment filed with the application record.'),
('RL-2025-000332', 'HA-2025-00293', '2025-12-08', 'HSP', 'Cash', NULL),
('RL-2026-000333', 'HA-2025-00293', '2026-02-14', 'SUP', 'InKind', 'Release completed during the scheduled program distribution.'),
('RL-2025-000334', 'HA-2025-00294', '2025-11-20', 'SUP', 'Cash', NULL),
('RL-2026-000335', 'HA-2025-00294', '2026-01-31', 'HSP', 'InKind', NULL),
('RL-2025-000336', 'HA-2025-00296', '2025-12-31', 'SUP', 'InKind', NULL),
('RL-2026-000337', 'HA-2025-00296', '2026-01-11', 'SUP', 'Cash', NULL),
('RL-2025-000338', 'HA-2025-00296', '2025-12-17', 'SUP', 'Cash', NULL),
('RL-2026-000339', 'HA-2025-00298', '2026-01-09', 'SUP', 'InKind', NULL),
('RL-2025-000340', 'HA-2025-00298', '2025-11-25', 'SUP', 'Cash', NULL),
('RL-2025-000341', 'HA-2025-00300', '2025-12-22', 'SUP', 'Cash', NULL),
('RL-2026-000342', 'HA-2025-00302', '2026-01-24', 'SUP', 'Cash', NULL),
('RL-2025-000343', 'HA-2025-00304', '2025-12-20', 'SUP', 'Cash', NULL),
('RL-2026-000344', 'HA-2025-00304', '2026-01-29', 'HSP', 'Cash', NULL),
('RL-2026-000345', 'HA-2025-00306', '2026-01-09', 'HSP', 'InKind', NULL),
('RL-2026-000346', 'HA-2025-00312', '2026-01-28', 'HSP', 'InKind', 'Supporting acknowledgment filed with the application record.'),
('RL-2026-000347', 'HA-2025-00312', '2026-01-28', 'HSP', 'Cash', NULL),
('RL-2026-000348', 'HA-2025-00312', '2026-03-16', 'HSP', 'Cash', NULL),
('RL-2025-000349', 'HA-2025-00313', '2025-11-25', 'HSP', 'Cash', 'Release completed during the scheduled program distribution.'),
('RL-2026-000350', 'HA-2025-00314', '2026-02-15', 'HSP', 'Cash', NULL),
('RL-2026-000351', 'HA-2025-00315', '2026-01-10', 'HSP', 'InKind', NULL),
('RL-2025-000352', 'HA-2025-00316', '2025-12-14', 'SUP', 'Cash', NULL),
('RL-2026-000353', 'HA-2025-00316', '2026-03-01', 'SUP', 'Cash', NULL),
('RL-2026-000354', 'HA-2025-00317', '2026-02-09', 'HSP', 'Cash', NULL),
('RL-2026-000355', 'HA-2025-00317', '2026-01-15', 'SUP', 'InKind', NULL),
('RL-2026-000356', 'HA-2025-00318', '2026-01-30', 'SUP', 'InKind', 'Release completed during the scheduled program distribution.'),
('RL-2026-000357', 'HA-2025-00319', '2026-02-06', 'SUP', 'Cash', NULL),
('RL-2025-000358', 'HA-2025-00320', '2025-12-22', 'HSP', 'Cash', NULL),
('RL-2026-000359', 'HA-2025-00321', '2026-03-01', 'SUP', 'Cash', NULL),
('RL-2025-000360', 'HA-2025-00322', '2025-12-27', 'SUP', 'Cash', NULL),
('RL-2026-000361', 'HA-2025-00322', '2026-03-30', 'HSP', 'InKind', NULL),
('RL-2026-000362', 'HA-2025-00323', '2026-01-16', 'SUP', 'Cash', NULL),
('RL-2025-000363', 'HA-2025-00325', '2025-12-25', 'HSP', 'InKind', 'Supporting acknowledgment filed with the application record.'),
('RL-2026-000364', 'HA-2025-00325', '2026-02-13', 'SUP', 'InKind', NULL),
('RL-2026-000365', 'HA-2025-00325', '2026-02-16', 'HSP', 'InKind', 'Receipt acknowledged by the registered household representative.'),
('RL-2026-000366', 'HA-2025-00330', '2026-01-23', 'HSP', 'InKind', NULL),
('RL-2026-000367', 'HA-2025-00330', '2026-03-26', 'HSP', 'Cash', NULL),
('RL-2026-000368', 'HA-2025-00332', '2026-02-01', 'SUP', 'Cash', NULL),
('RL-2026-000369', 'HA-2025-00335', '2026-03-11', 'SUP', 'Cash', 'Release completed during the scheduled program distribution.'),
('RL-2026-000370', 'HA-2025-00336', '2026-01-20', 'HSP', 'Cash', NULL),
('RL-2026-000371', 'HA-2025-00336', '2026-04-09', 'HSP', 'InKind', NULL),
('RL-2026-000372', 'HA-2025-00339', '2026-01-16', 'SUP', 'Cash', NULL),
('RL-2026-000373', 'HA-2025-00340', '2026-03-02', 'HSP', 'Cash', NULL),
('RL-2026-000374', 'HA-2025-00341', '2026-04-22', 'HSP', 'InKind', NULL),
('RL-2026-000375', 'HA-2025-00344', '2026-03-06', 'SUP', 'InKind', NULL),
('RL-2026-000376', 'HA-2025-00344', '2026-03-22', 'HSP', 'InKind', NULL),
('RL-2026-000377', 'HA-2025-00345', '2026-03-11', 'SUP', 'InKind', NULL),
('RL-2026-000378', 'HA-2025-00346', '2026-03-16', 'SUP', 'InKind', NULL),
('RL-2026-000379', 'HA-2025-00346', '2026-02-12', 'HSP', 'InKind', NULL),
('RL-2026-000380', 'HA-2025-00346', '2026-03-14', 'SUP', 'Cash', NULL),
('RL-2026-000381', 'HA-2025-00347', '2026-01-25', 'HSP', 'InKind', NULL),
('RL-2026-000382', 'HA-2025-00347', '2026-02-10', 'SUP', 'Cash', NULL),
('RL-2026-000383', 'HA-2025-00348', '2026-02-01', 'SUP', 'Cash', NULL),
('RL-2026-000384', 'HA-2025-00348', '2026-02-15', 'HSP', 'InKind', NULL),
('RL-2026-000385', 'HA-2025-00348', '2026-02-21', 'SUP', 'Cash', NULL),
('RL-2026-000386', 'HA-2025-00349', '2026-03-13', 'SUP', 'Cash', NULL),
('RL-2026-000387', 'HA-2025-00350', '2026-04-30', 'HSP', 'Cash', NULL),
('RL-2026-000388', 'HA-2025-00350', '2026-04-09', 'SUP', 'Cash', NULL),
('RL-2026-000389', 'HA-2026-00352', '2026-02-22', 'HSP', 'Cash', NULL),
('RL-2026-000390', 'HA-2026-00352', '2026-04-07', 'SUP', 'InKind', NULL),
('RL-2026-000391', 'HA-2026-00353', '2026-02-10', 'SUP', 'Cash', NULL),
('RL-2026-000392', 'HA-2026-00353', '2026-05-06', 'HSP', 'Cash', NULL),
('RL-2026-000393', 'HA-2026-00353', '2026-04-28', 'HSP', 'InKind', NULL),
('RL-2026-000394', 'HA-2026-00355', '2026-03-05', 'HSP', 'Cash', NULL),
('RL-2026-000395', 'HA-2026-00355', '2026-04-15', 'HSP', 'Cash', NULL),
('RL-2026-000396', 'HA-2026-00356', '2026-03-11', 'SUP', 'Cash', NULL),
('RL-2026-000397', 'HA-2026-00358', '2026-02-25', 'SUP', 'Cash', NULL),
('RL-2026-000398', 'HA-2026-00359', '2026-04-23', 'HSP', 'Cash', NULL),
('RL-2026-000399', 'HA-2026-00360', '2026-02-10', 'SUP', 'Cash', NULL),
('RL-2026-000400', 'HA-2026-00360', '2026-02-26', 'HSP', 'InKind', 'Supporting acknowledgment filed with the application record.');

INSERT INTO releases (rel_no, app_no, reldate, purpcode, reltype, remarks) VALUES
('RL-2026-000401', 'HA-2026-00361', '2026-05-15', 'HSP', 'InKind', NULL),
('RL-2026-000402', 'HA-2026-00362', '2026-04-05', 'SUP', 'Cash', NULL),
('RL-2026-000403', 'HA-2026-00362', '2026-06-24', 'SUP', 'InKind', NULL),
('RL-2026-000404', 'HA-2026-00364', '2026-03-03', 'HSP', 'Cash', NULL),
('RL-2026-000405', 'HA-2026-00364', '2026-04-28', 'SUP', 'Cash', NULL),
('RL-2026-000406', 'HA-2026-00365', '2026-03-10', 'SUP', 'Cash', NULL),
('RL-2026-000407', 'HA-2026-00366', '2026-04-18', 'SUP', 'Cash', NULL),
('RL-2026-000408', 'HA-2026-00366', '2026-03-09', 'SUP', 'InKind', NULL),
('RL-2026-000409', 'HA-2026-00367', '2026-03-23', 'HSP', 'InKind', NULL),
('RL-2026-000410', 'HA-2026-00367', '2026-03-30', 'HSP', 'InKind', NULL),
('RL-2026-000411', 'HA-2026-00367', '2026-05-06', 'SUP', 'Cash', NULL),
('RL-2026-000412', 'HA-2026-00369', '2026-05-09', 'SUP', 'Cash', 'Release completed during the scheduled program distribution.'),
('RL-2026-000413', 'HA-2026-00370', '2026-05-29', 'SUP', 'Cash', NULL),
('RL-2026-000414', 'HA-2026-00372', '2026-04-24', 'SUP', 'InKind', 'Receipt acknowledged by the registered household representative.'),
('RL-2026-000415', 'HA-2026-00373', '2026-02-17', 'SUP', 'Cash', NULL),
('RL-2026-000416', 'HA-2026-00377', '2026-02-19', 'SUP', 'InKind', NULL),
('RL-2026-000417', 'HA-2026-00379', '2026-04-19', 'SUP', 'InKind', NULL),
('RL-2026-000418', 'HA-2026-00379', '2026-04-15', 'SUP', 'Cash', NULL),
('RL-2026-000419', 'HA-2026-00379', '2026-05-07', 'SUP', 'InKind', NULL),
('RL-2026-000420', 'HA-2026-00381', '2026-04-29', 'HSP', 'InKind', NULL),
('RL-2026-000421', 'HA-2026-00383', '2026-03-12', 'SUP', 'Cash', NULL),
('RL-2026-000422', 'HA-2026-00384', '2026-04-15', 'HSP', 'Cash', NULL),
('RL-2026-000423', 'HA-2026-00384', '2026-04-30', 'HSP', 'InKind', NULL),
('RL-2026-000424', 'HA-2026-00384', '2026-07-02', 'SUP', 'Cash', 'Supporting acknowledgment filed with the application record.'),
('RL-2026-000425', 'HA-2026-00384', '2026-07-07', 'SUP', 'InKind', NULL),
('RL-2026-000426', 'HA-2026-00387', '2026-05-11', 'HSP', 'Cash', NULL),
('RL-2026-000427', 'HA-2026-00388', '2026-06-16', 'HSP', 'Cash', NULL),
('RL-2026-000428', 'HA-2026-00390', '2026-05-03', 'HSP', 'InKind', NULL),
('RL-2026-000429', 'HA-2026-00392', '2026-05-12', 'HSP', 'Cash', NULL),
('RL-2026-000430', 'HA-2026-00392', '2026-06-05', 'SUP', 'Cash', NULL),
('RL-2026-000431', 'HA-2026-00392', '2026-07-12', 'SUP', 'InKind', NULL),
('RL-2026-000432', 'HA-2026-00393', '2026-05-08', 'SUP', 'InKind', NULL),
('RL-2026-000433', 'HA-2026-00396', '2026-05-06', 'SUP', 'Cash', NULL),
('RL-2026-000434', 'HA-2026-00397', '2026-05-21', 'HSP', 'InKind', NULL),
('RL-2026-000435', 'HA-2026-00398', '2026-04-04', 'HSP', 'Cash', 'Release completed during the scheduled program distribution.'),
('RL-2026-000436', 'HA-2026-00398', '2026-05-19', 'SUP', 'Cash', 'Release completed during the scheduled program distribution.'),
('RL-2026-000437', 'HA-2026-00399', '2026-04-23', 'SUP', 'InKind', NULL),
('RL-2026-000438', 'HA-2026-00399', '2026-07-01', 'SUP', 'Cash', NULL),
('RL-2026-000439', 'HA-2026-00401', '2026-04-13', 'SUP', 'Cash', NULL),
('RL-2026-000440', 'HA-2026-00401', '2026-06-19', 'HSP', 'InKind', NULL),
('RL-2026-000441', 'HA-2026-00403', '2026-04-28', 'SUP', 'Cash', NULL),
('RL-2026-000442', 'HA-2026-00405', '2026-06-28', 'HSP', 'InKind', NULL),
('RL-2026-000443', 'HA-2026-00406', '2026-05-08', 'SUP', 'Cash', NULL),
('RL-2026-000444', 'HA-2026-00407', '2026-05-16', 'SUP', 'Cash', NULL),
('RL-2026-000445', 'HA-2026-00408', '2026-05-08', 'SUP', 'Cash', 'Receipt acknowledged by the registered household representative.'),
('RL-2026-000446', 'HA-2026-00415', '2026-07-01', 'HSP', 'Cash', NULL),
('RL-2026-000447', 'HA-2026-00415', '2026-05-04', 'HSP', 'Cash', NULL),
('RL-2026-000448', 'HA-2026-00415', '2026-06-26', 'SUP', 'InKind', NULL),
('RL-2026-000449', 'HA-2026-00415', '2026-07-01', 'HSP', 'Cash', NULL),
('RL-2026-000450', 'HA-2026-00416', '2026-05-05', 'HSP', 'InKind', NULL),
('RL-2026-000451', 'HA-2026-00416', '2026-06-26', 'HSP', 'Cash', NULL),
('RL-2026-000452', 'HA-2026-00417', '2026-06-11', 'HSP', 'Cash', NULL),
('RL-2026-000453', 'HA-2026-00419', '2026-06-03', 'SUP', 'Cash', NULL),
('RL-2026-000454', 'HA-2026-00419', '2026-05-02', 'SUP', 'Cash', NULL),
('RL-2026-000455', 'HA-2026-00419', '2026-06-06', 'SUP', 'Cash', 'Supporting acknowledgment filed with the application record.'),
('RL-2026-000456', 'HA-2026-00419', '2026-07-08', 'SUP', 'InKind', NULL),
('RL-2026-000457', 'HA-2026-00420', '2026-07-10', 'SUP', 'Cash', NULL),
('RL-2026-000458', 'HA-2026-00420', '2026-06-29', 'SUP', 'InKind', NULL),
('RL-2026-000459', 'HA-2026-00420', '2026-08-31', 'HSP', 'Cash', NULL),
('RL-2026-000460', 'HA-2026-00422', '2026-06-29', 'HSP', 'InKind', NULL),
('RL-2026-000461', 'HA-2026-00423', '2026-06-28', 'HSP', 'Cash', NULL),
('RL-2026-000462', 'HA-2026-00426', '2026-07-12', 'HSP', 'InKind', NULL),
('RL-2026-000463', 'HA-2026-00427', '2026-08-06', 'SUP', 'InKind', NULL),
('RL-2026-000464', 'HA-2026-00427', '2026-08-06', 'SUP', 'InKind', NULL),
('RL-2026-000465', 'HA-2026-00428', '2026-05-04', 'HSP', 'Cash', NULL),
('RL-2026-000466', 'HA-2026-00428', '2026-08-04', 'HSP', 'InKind', NULL),
('RL-2026-000467', 'HA-2026-00428', '2026-08-03', 'HSP', 'Cash', NULL),
('RL-2026-000468', 'HA-2026-00433', '2026-06-28', 'SUP', 'Cash', NULL),
('RL-2026-000469', 'HA-2026-00434', '2026-08-13', 'HSP', 'Cash', NULL),
('RL-2026-000470', 'HA-2026-00435', '2026-09-07', 'HSP', 'Cash', NULL),
('RL-2026-000471', 'HA-2026-00435', '2026-07-31', 'HSP', 'Cash', NULL),
('RL-2026-000472', 'HA-2026-00436', '2026-05-06', 'SUP', 'Cash', NULL),
('RL-2026-000473', 'HA-2026-00438', '2026-07-19', 'SUP', 'Cash', NULL),
('RL-2026-000474', 'HA-2026-00439', '2026-07-12', 'SUP', 'Cash', 'Release completed during the scheduled program distribution.'),
('RL-2026-000475', 'HA-2026-00441', '2026-08-28', 'SUP', 'Cash', 'Receipt acknowledged by the registered household representative.'),
('RL-2026-000476', 'HA-2026-00442', '2026-06-11', 'SUP', 'InKind', NULL),
('RL-2026-000477', 'HA-2026-00443', '2026-05-29', 'SUP', 'Cash', 'Supporting acknowledgment filed with the application record.'),
('RL-2026-000478', 'HA-2026-00445', '2026-06-20', 'HSP', 'Cash', NULL),
('RL-2026-000479', 'HA-2026-00447', '2026-06-28', 'HSP', 'Cash', NULL),
('RL-2026-000480', 'HA-2026-00447', '2026-09-06', 'SUP', 'Cash', NULL),
('RL-2026-000481', 'HA-2026-00447', '2026-07-21', 'HSP', 'InKind', NULL),
('RL-2026-000482', 'HA-2026-00449', '2026-08-18', 'SUP', 'InKind', NULL),
('RL-2026-000483', 'HA-2026-00449', '2026-08-15', 'SUP', 'InKind', NULL),
('RL-2026-000484', 'HA-2026-00449', '2026-08-13', 'SUP', 'InKind', NULL),
('RL-2026-000485', 'HA-2026-00449', '2026-10-09', 'SUP', 'InKind', NULL),
('RL-2026-000486', 'HA-2026-00450', '2026-07-12', 'HSP', 'InKind', NULL),
('RL-2026-000487', 'HA-2026-00451', '2026-08-20', 'SUP', 'InKind', NULL),
('RL-2026-000488', 'HA-2026-00452', '2026-07-28', 'HSP', 'InKind', NULL),
('RL-2026-000489', 'HA-2026-00452', '2026-09-01', 'HSP', 'Cash', NULL),
('RL-2026-000490', 'HA-2026-00455', '2026-06-22', 'HSP', 'Cash', 'Supporting acknowledgment filed with the application record.'),
('RL-2026-000491', 'HA-2026-00455', '2026-07-24', 'HSP', 'InKind', NULL),
('RL-2026-000492', 'HA-2026-00455', '2026-09-15', 'HSP', 'InKind', NULL),
('RL-2026-000493', 'HA-2026-00458', '2026-07-05', 'HSP', 'InKind', NULL),
('RL-2026-000494', 'HA-2026-00458', '2026-08-19', 'HSP', 'InKind', NULL),
('RL-2026-000495', 'HA-2026-00461', '2026-09-19', 'HSP', 'Cash', NULL),
('RL-2026-000496', 'HA-2026-00466', '2026-09-22', 'SUP', 'Cash', NULL),
('RL-2026-000497', 'HA-2026-00466', '2026-10-21', 'HSP', 'InKind', 'Release completed during the scheduled program distribution.'),
('RL-2026-000498', 'HA-2026-00466', '2026-09-17', 'HSP', 'Cash', 'Release completed during the scheduled program distribution.'),
('RL-2026-000499', 'HA-2026-00468', '2026-09-27', 'SUP', 'Cash', NULL),
('RL-2026-000500', 'HA-2026-00468', '2026-10-12', 'SUP', 'InKind', NULL);

INSERT INTO releases (rel_no, app_no, reldate, purpcode, reltype, remarks) VALUES
('RL-2026-000501', 'HA-2026-00469', '2026-10-16', 'SUP', 'Cash', NULL),
('RL-2026-000502', 'HA-2026-00469', '2026-09-27', 'SUP', 'Cash', NULL),
('RL-2026-000503', 'HA-2026-00472', '2026-09-10', 'HSP', 'Cash', NULL),
('RL-2026-000504', 'HA-2026-00473', '2026-09-20', 'HSP', 'Cash', NULL),
('RL-2026-000505', 'HA-2026-00473', '2026-08-26', 'HSP', 'Cash', NULL),
('RL-2026-000506', 'HA-2026-00474', '2026-08-12', 'SUP', 'Cash', 'Supporting acknowledgment filed with the application record.'),
('RL-2026-000507', 'HA-2026-00475', '2026-08-01', 'SUP', 'InKind', NULL),
('RL-2026-000508', 'HA-2026-00477', '2026-09-18', 'HSP', 'InKind', NULL),
('RL-2026-000509', 'HA-2026-00477', '2026-09-25', 'HSP', 'Cash', NULL),
('RL-2026-000510', 'HA-2026-00478', '2026-09-27', 'SUP', 'InKind', NULL),
('RL-2026-000511', 'HA-2026-00478', '2026-09-18', 'SUP', 'InKind', NULL),
('RL-2026-000512', 'HA-2026-00479', '2026-08-30', 'SUP', 'Cash', NULL),
('RL-2026-000513', 'HA-2026-00480', '2026-09-04', 'HSP', 'InKind', NULL),
('RL-2026-000514', 'HA-2026-00480', '2026-08-09', 'SUP', 'Cash', NULL),
('RL-2026-000515', 'HA-2026-00484', '2026-09-23', 'SUP', 'Cash', NULL),
('RL-2026-000516', 'HA-2026-00484', '2026-10-25', 'SUP', 'Cash', NULL),
('RL-2026-000517', 'HA-2026-00486', '2026-10-07', 'HSP', 'InKind', NULL),
('RL-2026-000518', 'HA-2026-00487', '2026-09-10', 'SUP', 'InKind', NULL),
('RL-2026-000519', 'HA-2026-00491', '2026-08-07', 'HSP', 'Cash', 'Release completed during the scheduled program distribution.'),
('RL-2026-000520', 'HA-2026-00492', '2026-10-27', 'HSP', 'InKind', NULL),
('RL-2026-000521', 'HA-2026-00493', '2026-10-06', 'HSP', 'InKind', 'Release completed during the scheduled program distribution.'),
('RL-2026-000522', 'HA-2026-00494', '2026-08-17', 'SUP', 'Cash', NULL),
('RL-2026-000523', 'HA-2026-00497', '2026-10-07', 'HSP', 'Cash', NULL),
('RL-2026-000524', 'HA-2026-00497', '2026-10-21', 'HSP', 'Cash', NULL),
('RL-2026-000525', 'HA-2026-00498', '2026-09-10', 'SUP', 'InKind', NULL),
('RL-2026-000526', 'HA-2026-00499', '2026-10-29', 'SUP', 'InKind', NULL),
('RL-2026-000527', 'HA-2026-00502', '2026-10-20', 'SUP', 'InKind', NULL),
('RL-2026-000528', 'HA-2026-00504', '2026-10-01', 'SUP', 'Cash', NULL),
('RL-2026-000529', 'HA-2026-00505', '2026-10-20', 'SUP', 'InKind', NULL),
('RL-2026-000530', 'HA-2026-00506', '2026-10-24', 'SUP', 'InKind', NULL),
('RL-2026-000531', 'HA-2026-00511', '2026-09-26', 'HSP', 'InKind', NULL),
('RL-2026-000532', 'HA-2026-00512', '2026-09-27', 'HSP', 'Cash', NULL),
('RL-2026-000533', 'HA-2026-00513', '2026-09-07', 'SUP', 'Cash', NULL),
('RL-2026-000534', 'HA-2026-00513', '2026-09-15', 'SUP', 'InKind', NULL),
('RL-2026-000535', 'HA-2026-00514', '2026-10-15', 'SUP', 'Cash', NULL),
('RL-2026-000536', 'HA-2026-00517', '2026-09-23', 'HSP', 'Cash', NULL),
('RL-2026-000537', 'HA-2026-00518', '2026-09-27', 'SUP', 'InKind', NULL),
('RL-2026-000538', 'HA-2026-00518', '2026-09-26', 'HSP', 'Cash', NULL),
('RL-2026-000539', 'HA-2026-00520', '2026-10-27', 'SUP', 'Cash', NULL),
('RL-2026-000540', 'HA-2026-00522', '2026-10-19', 'SUP', 'Cash', NULL),
('RL-2026-000541', 'HA-2026-00524', '2026-10-26', 'HSP', 'Cash', NULL),
('RL-2026-000542', 'HA-2026-00526', '2026-09-29', 'SUP', 'Cash', NULL),
('RL-2026-000543', 'HA-2026-00534', '2026-10-19', 'HSP', 'Cash', NULL),
('RL-2026-000544', 'HA-2026-00547', '2026-09-23', 'SUP', 'InKind', NULL);

INSERT INTO cashreleases (rel_no, amount, modecode, payref) VALUES
('RL-2025-000001', 5000, 'BNK', 'TR-2025-521663-1'),
('RL-2025-000005', 1500, 'BNK', 'DV-2025-892019-5'),
('RL-2025-000006', 3000, 'BNK', 'DV-2025-374478-6'),
('RL-2024-000007', 5000, 'CSH', 'PV-2024-642323-7'),
('RL-2025-000008', 4000, 'BNK', 'DV-2025-426974-8'),
('RL-2025-000010', 5000, 'BNK', 'PV-2025-426591-10'),
('RL-2024-000011', 1500, 'CHK', 'PV-2024-110626-11'),
('RL-2025-000013', 2500, 'CSH', 'PV-2025-331050-13'),
('RL-2025-000014', 2500, 'CHK', 'DV-2025-387151-14'),
('RL-2025-000017', 3500, 'BNK', 'DV-2025-353905-17'),
('RL-2025-000018', 3500, 'BNK', 'PV-2025-973850-18'),
('RL-2025-000020', 2000, 'CSH', 'TR-2025-346295-20'),
('RL-2024-000023', 5000, 'CHK', 'TR-2024-108142-23'),
('RL-2024-000025', 4000, 'CHK', 'TR-2024-179214-25'),
('RL-2025-000027', 3500, 'CSH', 'PV-2025-950549-27'),
('RL-2025-000029', 18000, 'CSH', 'DV-2025-720266-29'),
('RL-2025-000030', 1000, 'CSH', 'DV-2025-551840-30'),
('RL-2025-000031', 2000, 'BNK', 'PV-2025-368460-31'),
('RL-2025-000034', 4000, 'CSH', 'PV-2025-980125-34'),
('RL-2025-000035', 5000, 'CHK', 'DV-2025-491133-35'),
('RL-2025-000036', 7500, 'BNK', 'TR-2025-476367-36'),
('RL-2025-000037', 3500, 'CSH', 'PV-2025-266851-37'),
('RL-2025-000038', 12500, 'CSH', 'TR-2025-974251-38'),
('RL-2025-000039', 20000, 'BNK', 'PV-2025-461941-39'),
('RL-2025-000044', 12500, 'BNK', 'PV-2025-714021-44'),
('RL-2025-000047', 10000, 'BNK', 'TR-2025-989068-47'),
('RL-2025-000048', 3000, 'CSH', 'DV-2025-916411-48'),
('RL-2025-000049', 18000, 'BNK', 'PV-2025-625142-49'),
('RL-2025-000050', 3500, 'BNK', 'TR-2025-588446-50'),
('RL-2025-000051', 15000, 'CHK', 'TR-2025-675197-51'),
('RL-2025-000052', 2000, 'CHK', 'PV-2025-605203-52'),
('RL-2025-000053', 20000, 'BNK', 'DV-2025-851284-53'),
('RL-2025-000054', 4000, 'BNK', 'TR-2025-402915-54'),
('RL-2025-000055', 1000, 'CSH', 'TR-2025-765834-55'),
('RL-2025-000058', 18000, 'CHK', 'PV-2025-177520-58'),
('RL-2025-000059', 2500, 'BNK', 'DV-2025-402142-59'),
('RL-2025-000062', 10000, 'CSH', 'TR-2025-219929-62'),
('RL-2025-000064', 1500, 'BNK', 'TR-2025-970497-64'),
('RL-2025-000067', 5000, 'CSH', 'PV-2025-325126-67'),
('RL-2025-000068', 5000, 'CSH', 'PV-2025-646050-68'),
('RL-2025-000069', 5000, 'CSH', 'TR-2025-940487-69'),
('RL-2025-000070', 3500, 'CSH', 'DV-2025-262109-70'),
('RL-2025-000071', 3000, 'BNK', 'DV-2025-507717-71'),
('RL-2025-000072', 1000, 'BNK', 'DV-2025-909218-72'),
('RL-2025-000073', 2000, 'BNK', 'TR-2025-140689-73'),
('RL-2025-000074', 2500, 'CHK', 'PV-2025-724247-74'),
('RL-2025-000076', 4000, 'CHK', 'TR-2025-453408-76'),
('RL-2025-000078', 2500, 'BNK', 'TR-2025-877605-78'),
('RL-2025-000079', 18000, 'CSH', 'TR-2025-808448-79'),
('RL-2025-000083', 1000, 'CSH', 'TR-2025-476475-83'),
('RL-2025-000084', 20000, 'CSH', 'TR-2025-778837-84'),
('RL-2025-000089', 5000, 'CHK', 'PV-2025-725015-89'),
('RL-2025-000091', 5000, 'CHK', 'TR-2025-119693-91'),
('RL-2025-000092', 1000, 'CHK', 'DV-2025-525651-92'),
('RL-2025-000093', 3000, 'CHK', 'TR-2025-477259-93'),
('RL-2025-000094', 1500, 'CSH', 'DV-2025-355757-94'),
('RL-2025-000095', 7500, 'BNK', 'TR-2025-431841-95'),
('RL-2025-000096', 7500, 'BNK', 'DV-2025-663718-96'),
('RL-2025-000098', 1500, 'CSH', 'DV-2025-834542-98'),
('RL-2025-000101', 1000, 'CSH', 'TR-2025-563024-101'),
('RL-2025-000103', 1000, 'CSH', 'TR-2025-478540-103'),
('RL-2025-000104', 15000, 'BNK', 'PV-2025-575409-104'),
('RL-2025-000105', 5000, 'BNK', 'DV-2025-604731-105'),
('RL-2025-000106', 1500, 'BNK', 'TR-2025-668298-106'),
('RL-2025-000107', 4000, 'BNK', 'TR-2025-443167-107'),
('RL-2025-000111', 15000, 'BNK', 'PV-2025-921220-111'),
('RL-2025-000112', 3500, 'BNK', 'TR-2025-951041-112'),
('RL-2025-000113', 18000, 'BNK', 'DV-2025-155345-113'),
('RL-2025-000114', 15000, 'BNK', 'PV-2025-306507-114'),
('RL-2025-000116', 7500, 'BNK', 'DV-2025-207453-116'),
('RL-2025-000117', 3500, 'BNK', 'DV-2025-637807-117'),
('RL-2025-000118', 12500, 'CHK', 'DV-2025-215135-118'),
('RL-2025-000119', 4000, 'BNK', 'DV-2025-916449-119'),
('RL-2025-000121', 18000, 'CSH', 'PV-2025-924681-121'),
('RL-2025-000122', 1000, 'CHK', 'PV-2025-935248-122'),
('RL-2025-000124', 18000, 'CHK', 'DV-2025-248771-124'),
('RL-2025-000125', 20000, 'CSH', 'TR-2025-904897-125'),
('RL-2025-000126', 5000, 'CSH', 'TR-2025-278594-126'),
('RL-2025-000127', 15000, 'CSH', 'DV-2025-206669-127'),
('RL-2025-000128', 1500, 'BNK', 'PV-2025-549173-128'),
('RL-2025-000129', 5000, 'BNK', 'DV-2025-130163-129'),
('RL-2025-000132', 5000, 'CHK', 'TR-2025-249973-132'),
('RL-2025-000133', 2000, 'CSH', 'DV-2025-103634-133'),
('RL-2025-000136', 12500, 'BNK', 'PV-2025-712960-136'),
('RL-2025-000138', 3500, 'CHK', 'TR-2025-287508-138'),
('RL-2025-000139', 3000, 'CSH', 'TR-2025-108883-139'),
('RL-2025-000140', 3000, 'CHK', 'DV-2025-827131-140'),
('RL-2025-000143', 12500, 'BNK', 'PV-2025-514387-143'),
('RL-2025-000144', 12500, 'CSH', 'DV-2025-254753-144'),
('RL-2025-000146', 12500, 'CHK', 'DV-2025-911042-146'),
('RL-2025-000151', 15000, 'CSH', 'PV-2025-135693-151'),
('RL-2025-000152', 7500, 'BNK', 'PV-2025-403128-152'),
('RL-2025-000155', 10000, 'CSH', 'TR-2025-245746-155'),
('RL-2025-000156', 5000, 'BNK', 'TR-2025-217283-156'),
('RL-2025-000158', 7500, 'BNK', 'PV-2025-116569-158'),
('RL-2025-000161', 2500, 'BNK', 'PV-2025-587140-161'),
('RL-2025-000163', 7500, 'CSH', 'PV-2025-263336-163'),
('RL-2025-000165', 20000, 'CSH', 'TR-2025-518341-165'),
('RL-2025-000166', 18000, 'CHK', 'DV-2025-488743-166'),
('RL-2025-000167', 18000, 'CHK', 'PV-2025-185703-167');

INSERT INTO cashreleases (rel_no, amount, modecode, payref) VALUES
('RL-2025-000168', 7500, 'CHK', 'PV-2025-782311-168'),
('RL-2025-000174', 5000, 'CSH', 'TR-2025-360723-174'),
('RL-2025-000175', 1000, 'CSH', 'DV-2025-656836-175'),
('RL-2025-000176', 18000, 'BNK', 'TR-2025-258102-176'),
('RL-2025-000177', 18000, 'CSH', 'DV-2025-907176-177'),
('RL-2025-000179', 5000, 'BNK', 'DV-2025-412043-179'),
('RL-2025-000181', 5000, 'BNK', 'DV-2025-328455-181'),
('RL-2025-000184', 5000, 'CSH', 'TR-2025-980047-184'),
('RL-2025-000185', 20000, 'CSH', 'PV-2025-548591-185'),
('RL-2025-000186', 3500, 'CSH', 'TR-2025-465452-186'),
('RL-2025-000187', 12500, 'BNK', 'PV-2025-497236-187'),
('RL-2025-000188', 7500, 'CSH', 'TR-2025-807068-188'),
('RL-2025-000189', 3500, 'BNK', 'PV-2025-141080-189'),
('RL-2025-000190', 2000, 'CHK', 'DV-2025-330225-190'),
('RL-2025-000191', 3000, 'BNK', 'DV-2025-261963-191'),
('RL-2025-000192', 3500, 'BNK', 'PV-2025-947743-192'),
('RL-2025-000195', 20000, 'CHK', 'PV-2025-368023-195'),
('RL-2025-000196', 18000, 'CHK', 'PV-2025-274168-196'),
('RL-2025-000197', 20000, 'CHK', 'PV-2025-381608-197'),
('RL-2025-000198', 7500, 'BNK', 'DV-2025-392077-198'),
('RL-2025-000199', 2000, 'CSH', 'PV-2025-131339-199'),
('RL-2025-000202', 5000, 'BNK', 'PV-2025-209420-202'),
('RL-2025-000203', 1000, 'BNK', 'DV-2025-771655-203'),
('RL-2025-000204', 1000, 'BNK', 'PV-2025-429462-204'),
('RL-2025-000205', 12500, 'BNK', 'PV-2025-578542-205'),
('RL-2025-000210', 5000, 'BNK', 'PV-2025-772443-210'),
('RL-2025-000212', 3500, 'CHK', 'DV-2025-795253-212'),
('RL-2025-000213', 18000, 'BNK', 'PV-2025-644674-213'),
('RL-2025-000214', 3500, 'BNK', 'PV-2025-581817-214'),
('RL-2025-000216', 7500, 'BNK', 'DV-2025-339506-216'),
('RL-2025-000217', 7500, 'BNK', 'TR-2025-602364-217'),
('RL-2025-000218', 3500, 'CSH', 'TR-2025-957847-218'),
('RL-2025-000219', 3500, 'BNK', 'DV-2025-583649-219'),
('RL-2025-000223', 18000, 'CHK', 'DV-2025-707976-223'),
('RL-2025-000225', 12500, 'CSH', 'TR-2025-718349-225'),
('RL-2025-000228', 1000, 'BNK', 'PV-2025-383532-228'),
('RL-2025-000229', 5000, 'CSH', 'DV-2025-871700-229'),
('RL-2025-000230', 1000, 'BNK', 'DV-2025-704045-230'),
('RL-2025-000231', 1000, 'BNK', 'DV-2025-308784-231'),
('RL-2025-000232', 5000, 'CSH', 'TR-2025-895693-232'),
('RL-2025-000235', 3000, 'CSH', 'PV-2025-291599-235'),
('RL-2025-000236', 1000, 'CHK', 'TR-2025-710682-236'),
('RL-2025-000238', 2000, 'BNK', 'DV-2025-297928-238'),
('RL-2025-000240', 3000, 'BNK', 'PV-2025-758500-240'),
('RL-2025-000242', 2000, 'CSH', 'DV-2025-555608-242'),
('RL-2025-000245', 15000, 'BNK', 'TR-2025-130013-245'),
('RL-2025-000247', 7500, 'BNK', 'DV-2025-645093-247'),
('RL-2025-000249', 5000, 'CSH', 'DV-2025-523889-249'),
('RL-2025-000251', 12500, 'BNK', 'TR-2025-672863-251'),
('RL-2025-000256', 1500, 'CSH', 'DV-2025-982720-256'),
('RL-2025-000257', 15000, 'CSH', 'PV-2025-414807-257'),
('RL-2025-000259', 1500, 'BNK', 'TR-2025-152242-259'),
('RL-2025-000261', 5000, 'CHK', 'DV-2025-812449-261'),
('RL-2025-000264', 15000, 'BNK', 'DV-2025-929128-264'),
('RL-2025-000266', 3500, 'CHK', 'PV-2025-173405-266'),
('RL-2025-000267', 12500, 'CHK', 'PV-2025-219238-267'),
('RL-2025-000268', 5000, 'BNK', 'PV-2025-627455-268'),
('RL-2025-000280', 5000, 'CHK', 'PV-2025-153587-280'),
('RL-2025-000281', 10000, 'BNK', 'TR-2025-721603-281'),
('RL-2025-000286', 1500, 'CSH', 'TR-2025-469966-286'),
('RL-2025-000288', 12500, 'CSH', 'TR-2025-289386-288'),
('RL-2026-000289', 5000, 'BNK', 'DV-2026-149171-289'),
('RL-2025-000290', 2000, 'CHK', 'TR-2025-686734-290'),
('RL-2025-000292', 12500, 'BNK', 'TR-2025-182641-292'),
('RL-2025-000295', 4000, 'CSH', 'TR-2025-641975-295'),
('RL-2025-000296', 15000, 'CSH', 'PV-2025-989308-296'),
('RL-2026-000297', 1500, 'BNK', 'TR-2026-700068-297'),
('RL-2025-000298', 2000, 'CHK', 'DV-2025-760921-298'),
('RL-2025-000299', 12500, 'BNK', 'TR-2025-538123-299'),
('RL-2025-000300', 7500, 'BNK', 'DV-2025-389038-300'),
('RL-2025-000301', 2500, 'CHK', 'PV-2025-589203-301'),
('RL-2025-000302', 5000, 'BNK', 'DV-2025-383360-302'),
('RL-2025-000303', 15000, 'CHK', 'TR-2025-796814-303'),
('RL-2025-000304', 2500, 'CHK', 'PV-2025-252746-304'),
('RL-2025-000306', 4000, 'CSH', 'DV-2025-813447-306'),
('RL-2025-000309', 5000, 'BNK', 'DV-2025-203469-309'),
('RL-2025-000310', 2000, 'BNK', 'PV-2025-304434-310'),
('RL-2025-000311', 7500, 'BNK', 'PV-2025-450166-311'),
('RL-2025-000312', 10000, 'BNK', 'PV-2025-850444-312'),
('RL-2025-000314', 5000, 'BNK', 'DV-2025-176147-314'),
('RL-2025-000315', 1000, 'BNK', 'TR-2025-612481-315'),
('RL-2025-000320', 18000, 'BNK', 'DV-2025-783053-320'),
('RL-2025-000321', 3500, 'CSH', 'PV-2025-868126-321'),
('RL-2025-000322', 18000, 'BNK', 'DV-2025-856771-322'),
('RL-2025-000323', 7500, 'BNK', 'DV-2025-712503-323'),
('RL-2026-000325', 5000, 'CSH', 'TR-2026-546651-325'),
('RL-2026-000326', 3000, 'CSH', 'TR-2026-697153-326'),
('RL-2025-000327', 7500, 'BNK', 'DV-2025-843795-327'),
('RL-2026-000328', 3000, 'BNK', 'DV-2026-127052-328'),
('RL-2025-000329', 1500, 'CSH', 'TR-2025-736842-329'),
('RL-2026-000330', 3500, 'CSH', 'PV-2026-210023-330'),
('RL-2025-000332', 20000, 'BNK', 'TR-2025-620483-332'),
('RL-2025-000334', 1500, 'BNK', 'PV-2025-344370-334'),
('RL-2026-000337', 1500, 'CHK', 'DV-2026-894872-337'),
('RL-2025-000338', 5000, 'BNK', 'DV-2025-463310-338'),
('RL-2025-000340', 2500, 'BNK', 'TR-2025-509866-340'),
('RL-2025-000341', 1500, 'BNK', 'DV-2025-917154-341'),
('RL-2026-000342', 3000, 'BNK', 'TR-2026-837774-342'),
('RL-2025-000343', 1500, 'CHK', 'PV-2025-607758-343'),
('RL-2026-000344', 12500, 'CHK', 'DV-2026-390778-344');

INSERT INTO cashreleases (rel_no, amount, modecode, payref) VALUES
('RL-2026-000347', 18000, 'BNK', 'TR-2026-318968-347'),
('RL-2026-000348', 15000, 'BNK', 'PV-2026-510758-348'),
('RL-2025-000349', 3500, 'BNK', 'PV-2025-464647-349'),
('RL-2026-000350', 7500, 'CSH', 'PV-2026-907531-350'),
('RL-2025-000352', 1500, 'BNK', 'TR-2025-297108-352'),
('RL-2026-000353', 1500, 'BNK', 'TR-2026-753637-353'),
('RL-2026-000354', 7500, 'BNK', 'TR-2026-696340-354'),
('RL-2026-000357', 4000, 'BNK', 'DV-2026-414999-357'),
('RL-2025-000358', 5000, 'CHK', 'TR-2025-374497-358'),
('RL-2026-000359', 1000, 'BNK', 'PV-2026-542781-359'),
('RL-2025-000360', 2500, 'BNK', 'TR-2025-505774-360'),
('RL-2026-000362', 2000, 'BNK', 'TR-2026-167499-362'),
('RL-2026-000367', 7500, 'CSH', 'PV-2026-129112-367'),
('RL-2026-000368', 5000, 'BNK', 'DV-2026-224185-368'),
('RL-2026-000369', 2000, 'BNK', 'TR-2026-470144-369'),
('RL-2026-000370', 5000, 'CSH', 'DV-2026-131403-370'),
('RL-2026-000372', 3000, 'CSH', 'TR-2026-771180-372'),
('RL-2026-000373', 15000, 'CHK', 'PV-2026-598549-373'),
('RL-2026-000380', 2500, 'CSH', 'DV-2026-689887-380'),
('RL-2026-000382', 1000, 'CHK', 'DV-2026-165155-382'),
('RL-2026-000383', 3000, 'CSH', 'PV-2026-325125-383'),
('RL-2026-000385', 4000, 'BNK', 'TR-2026-133644-385'),
('RL-2026-000386', 1500, 'CSH', 'DV-2026-656316-386'),
('RL-2026-000387', 20000, 'BNK', 'TR-2026-796945-387'),
('RL-2026-000388', 4000, 'BNK', 'DV-2026-350099-388'),
('RL-2026-000389', 10000, 'CHK', 'DV-2026-326658-389'),
('RL-2026-000391', 3000, 'BNK', 'PV-2026-962540-391'),
('RL-2026-000392', 10000, 'CHK', 'PV-2026-866565-392'),
('RL-2026-000394', 3500, 'CHK', 'TR-2026-398510-394'),
('RL-2026-000395', 12500, 'BNK', 'TR-2026-129775-395'),
('RL-2026-000396', 5000, 'CHK', 'DV-2026-427258-396'),
('RL-2026-000397', 1000, 'CSH', 'DV-2026-513402-397'),
('RL-2026-000398', 12500, 'CHK', 'DV-2026-650848-398'),
('RL-2026-000399', 3000, 'CHK', 'DV-2026-794861-399'),
('RL-2026-000402', 1000, 'BNK', 'DV-2026-462878-402'),
('RL-2026-000404', 10000, 'BNK', 'DV-2026-859771-404'),
('RL-2026-000405', 4000, 'CSH', 'DV-2026-461651-405'),
('RL-2026-000406', 4000, 'CSH', 'TR-2026-697541-406'),
('RL-2026-000407', 1500, 'CSH', 'DV-2026-291716-407'),
('RL-2026-000411', 4000, 'CSH', 'DV-2026-340577-411'),
('RL-2026-000412', 1500, 'CSH', 'PV-2026-168610-412'),
('RL-2026-000413', 5000, 'BNK', 'PV-2026-180711-413'),
('RL-2026-000415', 4000, 'CHK', 'DV-2026-315026-415'),
('RL-2026-000418', 2000, 'BNK', 'PV-2026-272052-418'),
('RL-2026-000421', 1500, 'CSH', 'DV-2026-527439-421'),
('RL-2026-000422', 18000, 'CSH', 'TR-2026-593229-422'),
('RL-2026-000424', 2000, 'CSH', 'TR-2026-155508-424'),
('RL-2026-000426', 18000, 'BNK', 'TR-2026-608515-426'),
('RL-2026-000427', 15000, 'BNK', 'PV-2026-884691-427'),
('RL-2026-000429', 7500, 'BNK', 'PV-2026-987508-429'),
('RL-2026-000430', 1000, 'BNK', 'TR-2026-618201-430'),
('RL-2026-000433', 1000, 'BNK', 'DV-2026-777563-433'),
('RL-2026-000435', 10000, 'CSH', 'PV-2026-850263-435'),
('RL-2026-000436', 1500, 'BNK', 'DV-2026-237162-436'),
('RL-2026-000438', 4000, 'BNK', 'TR-2026-165313-438'),
('RL-2026-000439', 1500, 'BNK', 'DV-2026-730819-439'),
('RL-2026-000441', 1500, 'CSH', 'DV-2026-221066-441'),
('RL-2026-000443', 3000, 'CSH', 'PV-2026-695558-443'),
('RL-2026-000444', 4000, 'CSH', 'TR-2026-726197-444'),
('RL-2026-000445', 3000, 'CSH', 'DV-2026-578454-445'),
('RL-2026-000446', 15000, 'BNK', 'DV-2026-134526-446'),
('RL-2026-000447', 7500, 'CSH', 'DV-2026-875196-447'),
('RL-2026-000449', 10000, 'BNK', 'DV-2026-874975-449'),
('RL-2026-000451', 20000, 'BNK', 'TR-2026-523225-451'),
('RL-2026-000452', 10000, 'CSH', 'TR-2026-198524-452'),
('RL-2026-000453', 1000, 'BNK', 'TR-2026-546319-453'),
('RL-2026-000454', 2000, 'BNK', 'PV-2026-103743-454'),
('RL-2026-000455', 1500, 'CSH', 'TR-2026-392755-455'),
('RL-2026-000457', 1000, 'CHK', 'TR-2026-364539-457'),
('RL-2026-000459', 15000, 'BNK', 'PV-2026-510877-459'),
('RL-2026-000461', 10000, 'CHK', 'TR-2026-151144-461'),
('RL-2026-000465', 12500, 'CSH', 'PV-2026-655632-465'),
('RL-2026-000467', 12500, 'CSH', 'TR-2026-642996-467'),
('RL-2026-000468', 3000, 'CHK', 'PV-2026-271248-468'),
('RL-2026-000469', 10000, 'CHK', 'PV-2026-869304-469'),
('RL-2026-000470', 5000, 'BNK', 'PV-2026-437306-470'),
('RL-2026-000471', 7500, 'CHK', 'TR-2026-256223-471'),
('RL-2026-000472', 5000, 'CSH', 'DV-2026-858947-472'),
('RL-2026-000473', 3000, 'CHK', 'DV-2026-552068-473'),
('RL-2026-000474', 4000, 'BNK', 'TR-2026-886311-474'),
('RL-2026-000475', 2000, 'CSH', 'DV-2026-428867-475'),
('RL-2026-000477', 2000, 'BNK', 'PV-2026-538573-477'),
('RL-2026-000478', 10000, 'BNK', 'TR-2026-443249-478'),
('RL-2026-000479', 7500, 'BNK', 'PV-2026-387790-479'),
('RL-2026-000480', 1500, 'CHK', 'TR-2026-358277-480'),
('RL-2026-000489', 20000, 'CSH', 'PV-2026-452751-489'),
('RL-2026-000490', 12500, 'CHK', 'TR-2026-589656-490'),
('RL-2026-000495', 7500, 'BNK', 'TR-2026-517789-495'),
('RL-2026-000496', 2500, 'CHK', 'DV-2026-302477-496'),
('RL-2026-000498', 15000, 'BNK', 'TR-2026-203479-498'),
('RL-2026-000499', 2000, 'CSH', 'TR-2026-479047-499'),
('RL-2026-000501', 3000, 'CHK', 'TR-2026-605750-501'),
('RL-2026-000502', 2500, 'CHK', 'TR-2026-375333-502'),
('RL-2026-000503', 15000, 'BNK', 'DV-2026-948254-503'),
('RL-2026-000504', 15000, 'BNK', 'TR-2026-475482-504'),
('RL-2026-000505', 20000, 'CSH', 'DV-2026-934531-505'),
('RL-2026-000506', 4000, 'CSH', 'TR-2026-254875-506'),
('RL-2026-000509', 15000, 'CHK', 'DV-2026-470522-509'),
('RL-2026-000512', 3000, 'BNK', 'PV-2026-704711-512'),
('RL-2026-000514', 5000, 'BNK', 'PV-2026-791688-514');

INSERT INTO cashreleases (rel_no, amount, modecode, payref) VALUES
('RL-2026-000515', 5000, 'CSH', 'DV-2026-294229-515'),
('RL-2026-000516', 5000, 'CSH', 'TR-2026-925787-516'),
('RL-2026-000519', 5000, 'CSH', 'PV-2026-673802-519'),
('RL-2026-000522', 2500, 'CSH', 'PV-2026-289882-522'),
('RL-2026-000523', 18000, 'BNK', 'PV-2026-849191-523'),
('RL-2026-000524', 20000, 'BNK', 'DV-2026-982982-524'),
('RL-2026-000528', 3000, 'CSH', 'DV-2026-652748-528'),
('RL-2026-000532', 3500, 'CHK', 'TR-2026-610732-532'),
('RL-2026-000533', 1500, 'CHK', 'PV-2026-457920-533'),
('RL-2026-000535', 2500, 'CHK', 'DV-2026-805086-535'),
('RL-2026-000536', 10000, 'BNK', 'TR-2026-192352-536'),
('RL-2026-000538', 20000, 'BNK', 'TR-2026-361770-538'),
('RL-2026-000539', 2500, 'CSH', 'PV-2026-600771-539'),
('RL-2026-000540', 1000, 'BNK', 'DV-2026-132622-540'),
('RL-2026-000541', 12500, 'BNK', 'PV-2026-128857-541'),
('RL-2026-000542', 4000, 'BNK', 'DV-2026-593377-542'),
('RL-2026-000543', 12500, 'BNK', 'DV-2026-140875-543');

INSERT INTO inkindreleases (rel_no, itemcode, qty) VALUES
('RL-2024-000002', 'IT08', 1),
('RL-2024-000003', 'IT07', 2),
('RL-2025-000004', 'IT08', 4),
('RL-2025-000009', 'IT05', 2),
('RL-2025-000012', 'IT05', 1),
('RL-2025-000015', 'IT01', 15),
('RL-2025-000016', 'IT02', 15),
('RL-2025-000019', 'IT04', 3),
('RL-2024-000021', 'IT06', 3),
('RL-2025-000022', 'IT05', 1),
('RL-2025-000024', 'IT04', 4),
('RL-2025-000026', 'IT07', 3),
('RL-2025-000028', 'IT03', 15),
('RL-2025-000032', 'IT03', 8),
('RL-2025-000033', 'IT07', 1),
('RL-2025-000040', 'IT05', 2),
('RL-2025-000041', 'IT07', 2),
('RL-2025-000042', 'IT05', 2),
('RL-2025-000043', 'IT05', 4),
('RL-2025-000045', 'IT05', 1),
('RL-2025-000046', 'IT03', 12),
('RL-2025-000056', 'IT07', 4),
('RL-2025-000057', 'IT05', 3),
('RL-2025-000060', 'IT07', 4),
('RL-2025-000061', 'IT05', 3),
('RL-2025-000063', 'IT06', 2),
('RL-2025-000065', 'IT08', 2),
('RL-2025-000066', 'IT01', 4),
('RL-2025-000075', 'IT03', 8),
('RL-2025-000077', 'IT08', 4),
('RL-2025-000080', 'IT04', 3),
('RL-2025-000081', 'IT08', 2),
('RL-2025-000082', 'IT03', 10),
('RL-2025-000085', 'IT01', 8),
('RL-2025-000086', 'IT06', 1),
('RL-2025-000087', 'IT07', 4),
('RL-2025-000088', 'IT06', 3),
('RL-2025-000090', 'IT04', 4),
('RL-2025-000097', 'IT05', 4),
('RL-2025-000099', 'IT07', 3),
('RL-2025-000100', 'IT04', 1),
('RL-2025-000102', 'IT08', 4),
('RL-2025-000108', 'IT03', 15),
('RL-2025-000109', 'IT02', 12),
('RL-2025-000110', 'IT07', 1),
('RL-2025-000115', 'IT07', 2),
('RL-2025-000120', 'IT04', 4),
('RL-2025-000123', 'IT06', 3),
('RL-2025-000130', 'IT05', 3),
('RL-2025-000131', 'IT06', 3),
('RL-2025-000134', 'IT04', 4),
('RL-2025-000135', 'IT02', 4),
('RL-2025-000137', 'IT05', 2),
('RL-2025-000141', 'IT04', 1),
('RL-2025-000142', 'IT07', 1),
('RL-2025-000145', 'IT07', 4),
('RL-2025-000147', 'IT05', 2),
('RL-2025-000148', 'IT06', 1),
('RL-2025-000149', 'IT08', 3),
('RL-2025-000150', 'IT07', 2),
('RL-2025-000153', 'IT06', 1),
('RL-2025-000154', 'IT05', 4),
('RL-2025-000157', 'IT02', 10),
('RL-2025-000159', 'IT01', 10),
('RL-2025-000160', 'IT06', 3),
('RL-2025-000162', 'IT02', 8),
('RL-2025-000164', 'IT04', 1),
('RL-2025-000169', 'IT08', 4),
('RL-2025-000170', 'IT04', 1),
('RL-2025-000171', 'IT07', 3),
('RL-2025-000172', 'IT07', 4),
('RL-2025-000173', 'IT04', 1),
('RL-2025-000178', 'IT07', 1),
('RL-2025-000180', 'IT08', 2),
('RL-2025-000182', 'IT01', 4),
('RL-2025-000183', 'IT01', 12),
('RL-2025-000193', 'IT05', 3),
('RL-2025-000194', 'IT03', 15),
('RL-2025-000200', 'IT04', 2),
('RL-2025-000201', 'IT02', 15),
('RL-2025-000206', 'IT08', 2),
('RL-2025-000207', 'IT05', 4),
('RL-2025-000208', 'IT08', 4),
('RL-2025-000209', 'IT05', 3),
('RL-2025-000211', 'IT05', 1),
('RL-2025-000215', 'IT04', 2),
('RL-2025-000220', 'IT07', 1),
('RL-2025-000221', 'IT04', 2),
('RL-2025-000222', 'IT04', 4),
('RL-2025-000224', 'IT06', 3),
('RL-2025-000226', 'IT07', 1),
('RL-2025-000227', 'IT04', 3),
('RL-2025-000233', 'IT08', 2),
('RL-2025-000234', 'IT08', 1),
('RL-2025-000237', 'IT01', 4),
('RL-2025-000239', 'IT07', 3),
('RL-2025-000241', 'IT03', 10),
('RL-2025-000243', 'IT05', 2),
('RL-2025-000244', 'IT07', 2),
('RL-2025-000246', 'IT08', 2);

INSERT INTO inkindreleases (rel_no, itemcode, qty) VALUES
('RL-2025-000248', 'IT04', 1),
('RL-2025-000250', 'IT01', 12),
('RL-2025-000252', 'IT05', 3),
('RL-2025-000253', 'IT04', 4),
('RL-2025-000254', 'IT08', 1),
('RL-2025-000255', 'IT01', 8),
('RL-2025-000258', 'IT06', 2),
('RL-2025-000260', 'IT02', 15),
('RL-2025-000262', 'IT01', 10),
('RL-2025-000263', 'IT03', 12),
('RL-2025-000265', 'IT02', 6),
('RL-2025-000269', 'IT05', 4),
('RL-2025-000270', 'IT04', 3),
('RL-2025-000271', 'IT01', 10),
('RL-2025-000272', 'IT04', 2),
('RL-2025-000273', 'IT08', 4),
('RL-2025-000274', 'IT04', 2),
('RL-2025-000275', 'IT03', 4),
('RL-2026-000276', 'IT03', 4),
('RL-2025-000277', 'IT05', 4),
('RL-2025-000278', 'IT03', 8),
('RL-2025-000279', 'IT06', 4),
('RL-2025-000282', 'IT02', 10),
('RL-2025-000283', 'IT08', 2),
('RL-2025-000284', 'IT01', 8),
('RL-2025-000285', 'IT04', 4),
('RL-2025-000287', 'IT08', 2),
('RL-2025-000291', 'IT02', 15),
('RL-2025-000293', 'IT07', 4),
('RL-2025-000294', 'IT04', 3),
('RL-2025-000305', 'IT08', 1),
('RL-2025-000307', 'IT06', 4),
('RL-2025-000308', 'IT04', 1),
('RL-2025-000313', 'IT06', 3),
('RL-2025-000316', 'IT07', 1),
('RL-2025-000317', 'IT04', 1),
('RL-2025-000318', 'IT01', 4),
('RL-2025-000319', 'IT01', 15),
('RL-2025-000324', 'IT05', 2),
('RL-2025-000331', 'IT04', 2),
('RL-2026-000333', 'IT05', 2),
('RL-2026-000335', 'IT02', 6),
('RL-2025-000336', 'IT08', 2),
('RL-2026-000339', 'IT05', 3),
('RL-2026-000345', 'IT03', 12),
('RL-2026-000346', 'IT03', 8),
('RL-2026-000351', 'IT03', 12),
('RL-2026-000355', 'IT08', 1),
('RL-2026-000356', 'IT07', 1),
('RL-2026-000361', 'IT02', 12),
('RL-2025-000363', 'IT01', 8),
('RL-2026-000364', 'IT08', 3),
('RL-2026-000365', 'IT01', 8),
('RL-2026-000366', 'IT04', 2),
('RL-2026-000371', 'IT03', 6),
('RL-2026-000374', 'IT04', 3),
('RL-2026-000375', 'IT08', 4),
('RL-2026-000376', 'IT01', 12),
('RL-2026-000377', 'IT06', 1),
('RL-2026-000378', 'IT05', 1),
('RL-2026-000379', 'IT01', 4),
('RL-2026-000381', 'IT04', 4),
('RL-2026-000384', 'IT03', 6),
('RL-2026-000390', 'IT06', 2),
('RL-2026-000393', 'IT04', 3),
('RL-2026-000400', 'IT02', 4),
('RL-2026-000401', 'IT03', 10),
('RL-2026-000403', 'IT05', 4),
('RL-2026-000408', 'IT07', 3),
('RL-2026-000409', 'IT01', 12),
('RL-2026-000410', 'IT03', 4),
('RL-2026-000414', 'IT05', 1),
('RL-2026-000416', 'IT05', 2),
('RL-2026-000417', 'IT06', 2),
('RL-2026-000419', 'IT08', 1),
('RL-2026-000420', 'IT03', 8),
('RL-2026-000423', 'IT04', 3),
('RL-2026-000425', 'IT08', 2),
('RL-2026-000428', 'IT01', 10),
('RL-2026-000431', 'IT07', 4),
('RL-2026-000432', 'IT07', 3),
('RL-2026-000434', 'IT04', 4),
('RL-2026-000437', 'IT08', 4),
('RL-2026-000440', 'IT04', 4),
('RL-2026-000442', 'IT03', 8),
('RL-2026-000448', 'IT06', 3),
('RL-2026-000450', 'IT03', 8),
('RL-2026-000456', 'IT07', 3),
('RL-2026-000458', 'IT08', 4),
('RL-2026-000460', 'IT03', 10),
('RL-2026-000462', 'IT02', 6),
('RL-2026-000463', 'IT07', 4),
('RL-2026-000464', 'IT05', 4),
('RL-2026-000466', 'IT04', 3),
('RL-2026-000476', 'IT07', 3),
('RL-2026-000481', 'IT01', 12),
('RL-2026-000482', 'IT06', 4),
('RL-2026-000483', 'IT06', 2),
('RL-2026-000484', 'IT05', 4),
('RL-2026-000485', 'IT05', 2);

INSERT INTO inkindreleases (rel_no, itemcode, qty) VALUES
('RL-2026-000486', 'IT01', 6),
('RL-2026-000487', 'IT07', 4),
('RL-2026-000488', 'IT03', 12),
('RL-2026-000491', 'IT04', 2),
('RL-2026-000492', 'IT04', 3),
('RL-2026-000493', 'IT02', 8),
('RL-2026-000494', 'IT02', 4),
('RL-2026-000497', 'IT01', 4),
('RL-2026-000500', 'IT08', 2),
('RL-2026-000507', 'IT08', 1),
('RL-2026-000508', 'IT03', 12),
('RL-2026-000510', 'IT07', 3),
('RL-2026-000511', 'IT05', 4),
('RL-2026-000513', 'IT04', 3),
('RL-2026-000517', 'IT01', 4),
('RL-2026-000518', 'IT07', 2),
('RL-2026-000520', 'IT03', 8),
('RL-2026-000521', 'IT03', 12),
('RL-2026-000525', 'IT05', 1),
('RL-2026-000526', 'IT05', 4),
('RL-2026-000527', 'IT06', 2),
('RL-2026-000529', 'IT07', 3),
('RL-2026-000530', 'IT08', 1),
('RL-2026-000531', 'IT01', 10),
('RL-2026-000534', 'IT05', 1),
('RL-2026-000537', 'IT05', 3),
('RL-2026-000544', 'IT05', 1);

COMMIT;

-- Triggers and stored procedures
DELIMITER $$

CREATE TRIGGER trg_households_bi BEFORE INSERT ON households FOR EACH ROW
BEGIN
  IF NEW.regdate > CURDATE() OR NEW.incdate > CURDATE() THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Registration and income dates cannot be in the future.';
  END IF;
END$$

CREATE TRIGGER trg_households_bu BEFORE UPDATE ON households FOR EACH ROW
BEGIN
  IF NEW.hh_no <> OLD.hh_no THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The household reference cannot be changed.';
  END IF;
  IF NEW.regdate > CURDATE() OR NEW.incdate > CURDATE() THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Registration and income dates cannot be in the future.';
  END IF;
  IF NEW.regdate > OLD.regdate AND EXISTS (SELECT 1 FROM applications a
        WHERE a.hh_no = NEW.hh_no AND a.appdate < NEW.regdate) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Registration date would be after one of this household''s applications.';
  END IF;
END$$

CREATE TRIGGER trg_applications_bi BEFORE INSERT ON applications FOR EACH ROW
BEGIN
  DECLARE v_reg DATE;
  SELECT regdate INTO v_reg FROM households WHERE hh_no = NEW.hh_no;
  IF NEW.statcode <> 'SUB' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'A new application must start as Submitted.';
  END IF;
  IF NEW.appdate > CURDATE() OR NEW.incdate > CURDATE() THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Application and income dates cannot be in the future.';
  END IF;
  IF NEW.appdate < v_reg THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The application date cannot precede household registration.';
  END IF;
END$$

CREATE TRIGGER trg_applications_bu BEFORE UPDATE ON applications FOR EACH ROW
BEGIN
  DECLARE v_reg DATE;
  IF NEW.app_no <> OLD.app_no THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The application reference cannot be changed.';
  END IF;
  IF NEW.appdate > CURDATE() OR NEW.decdate > CURDATE() OR NEW.incdate > CURDATE() THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Application, decision and income dates cannot be in the future.';
  END IF;
  SELECT regdate INTO v_reg FROM households WHERE hh_no = NEW.hh_no;
  IF NEW.appdate < v_reg THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The application date cannot precede household registration.';
  END IF;
  IF NEW.statcode = 'APR' AND OLD.statcode <> 'APR' AND NOT (
       (NEW.aidtype = 'HousingPlacement' AND EXISTS (SELECT 1 FROM placementapps p WHERE p.app_no = NEW.app_no))
    OR (NEW.aidtype = 'HomeRepair'       AND EXISTS (SELECT 1 FROM repairapps   r WHERE r.app_no = NEW.app_no))) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Placement or repair details must be complete before approval.';
  END IF;
  IF NEW.aidtype <> OLD.aidtype AND (
       EXISTS (SELECT 1 FROM placementapps p WHERE p.app_no = NEW.app_no)
    OR EXISTS (SELECT 1 FROM repairapps   r WHERE r.app_no = NEW.app_no)) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Remove the stream details before changing the assistance stream.';
  END IF;
  IF (EXISTS (SELECT 1 FROM allocations al WHERE al.app_no = OLD.app_no)
      OR EXISTS (SELECT 1 FROM releases rl WHERE rl.app_no = OLD.app_no))
     AND (NEW.hh_no <> OLD.hh_no OR NEW.statcode <> 'APR' OR NEW.decdate <> OLD.decdate
          OR NEW.hhsize <> OLD.hhsize OR NEW.appdate <> OLD.appdate) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'This application has allocations or releases; its household, dates, decision and size cannot be changed.';
  END IF;
END$$

CREATE TRIGGER trg_placementapps_bi BEFORE INSERT ON placementapps FOR EACH ROW
BEGIN
  IF (SELECT aidtype FROM applications WHERE app_no = NEW.app_no) <> 'HousingPlacement' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Placement details are only for HousingPlacement applications.';
  END IF;
END$$

CREATE TRIGGER trg_placementapps_bu BEFORE UPDATE ON placementapps FOR EACH ROW
BEGIN
  IF NEW.app_no <> OLD.app_no THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The application reference cannot be changed.';
  END IF;
END$$

CREATE TRIGGER trg_repairapps_bi BEFORE INSERT ON repairapps FOR EACH ROW
BEGIN
  IF (SELECT aidtype FROM applications WHERE app_no = NEW.app_no) <> 'HomeRepair' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Repair details are only for HomeRepair applications.';
  END IF;
END$$

CREATE TRIGGER trg_repairapps_bu BEFORE UPDATE ON repairapps FOR EACH ROW
BEGIN
  IF NEW.app_no <> OLD.app_no THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The application reference cannot be changed.';
  END IF;
END$$

CREATE TRIGGER trg_releases_bi BEFORE INSERT ON releases FOR EACH ROW
BEGIN
  DECLARE v_stat VARCHAR(3); DECLARE v_dec DATE;
  SELECT statcode, decdate INTO v_stat, v_dec FROM applications WHERE app_no = NEW.app_no;
  IF v_stat <> 'APR' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Releases can only be recorded for an approved application.';
  END IF;
  IF NEW.reldate < v_dec OR NEW.reldate > CURDATE() THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The release date must be on or after the decision and not in the future.';
  END IF;
END$$

CREATE TRIGGER trg_releases_bu BEFORE UPDATE ON releases FOR EACH ROW
BEGIN
  DECLARE v_dec DATE;
  IF NEW.rel_no <> OLD.rel_no OR NEW.app_no <> OLD.app_no THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Release reference and application attribution cannot be changed.';
  END IF;
  IF NEW.reltype <> OLD.reltype THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Cash and in-kind form cannot be switched on a saved release.';
  END IF;
  SELECT decdate INTO v_dec FROM applications WHERE app_no = NEW.app_no;
  IF NEW.reldate < v_dec OR NEW.reldate > CURDATE() THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The release date must be on or after the decision and not in the future.';
  END IF;
END$$

CREATE TRIGGER trg_cashreleases_bi BEFORE INSERT ON cashreleases FOR EACH ROW
BEGIN
  IF (SELECT reltype FROM releases WHERE rel_no = NEW.rel_no) <> 'Cash' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Cash details are only for Cash releases.';
  END IF;
END$$

CREATE TRIGGER trg_inkindreleases_bi BEFORE INSERT ON inkindreleases FOR EACH ROW
BEGIN
  IF (SELECT reltype FROM releases WHERE rel_no = NEW.rel_no) <> 'InKind' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Item details are only for InKind releases.';
  END IF;
END$$

CREATE TRIGGER trg_housingunits_bi BEFORE INSERT ON housingunits FOR EACH ROW
BEGIN
  IF NEW.recdate > CURDATE() THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The record date cannot be in the future.';
  END IF;
  IF NEW.statcode NOT IN ('AVL','MNT') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'A new unit must start as Available or Maintenance.';
  END IF;
END$$

CREATE TRIGGER trg_housingunits_bu BEFORE UPDATE ON housingunits FOR EACH ROW
BEGIN
  DECLARE v_active VARCHAR(3) DEFAULT NULL;
  DECLARE v_size   SMALLINT   DEFAULT NULL;
  DECLARE v_first  DATE       DEFAULT NULL;

  IF NEW.unit_no <> OLD.unit_no THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The unit reference cannot be changed.';
  END IF;
  IF NEW.recdate > CURDATE() THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The record date cannot be in the future.';
  END IF;

  SELECT al.statcode, ap.hhsize INTO v_active, v_size
    FROM allocations al
    JOIN applications ap ON ap.app_no = al.app_no
   WHERE al.unit_no = NEW.unit_no AND al.statcode IN ('RSV','OCC')
   LIMIT 1;

  IF v_active IS NOT NULL AND NEW.statcode <> v_active THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'This unit has an active reservation or occupancy; end or cancel it before changing the unit state.';
  END IF;
  IF v_active IS NULL AND NEW.statcode IN ('RSV','OCC') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Reserved and Occupied are set only through the allocation procedures.';
  END IF;
  IF v_size IS NOT NULL AND NEW.capacity < v_size THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Capacity cannot be lower than the household size of the active allocation.';
  END IF;

  SELECT MIN(allocdt) INTO v_first FROM allocations WHERE unit_no = NEW.unit_no;
  IF v_first IS NOT NULL AND NEW.recdate > v_first THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The record date cannot be after the unit''s first allocation.';
  END IF;
END$$

CREATE TRIGGER trg_allocations_bi BEFORE INSERT ON allocations FOR EACH ROW
BEGIN
  DECLARE v_appstat VARCHAR(3);
  DECLARE v_decdate DATE;
  DECLARE v_size    SMALLINT;
  DECLARE v_ustat   VARCHAR(3);
  DECLARE v_recdate DATE;
  DECLARE v_cap     SMALLINT;

  SELECT statcode, decdate, hhsize INTO v_appstat, v_decdate, v_size
    FROM applications WHERE app_no = NEW.app_no;
  SELECT statcode, recdate, capacity INTO v_ustat, v_recdate, v_cap
    FROM housingunits WHERE unit_no = NEW.unit_no;

  IF v_appstat <> 'APR' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only an approved placement application can be allocated a unit.';
  END IF;
  IF NEW.allocdt > CURDATE() OR NEW.moveindt > CURDATE() OR NEW.enddate > CURDATE() THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Allocation, move-in and end dates cannot be in the future.';
  END IF;
  IF NEW.allocdt < v_decdate THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The allocation date cannot precede the approval date.';
  END IF;
  IF NEW.allocdt < v_recdate THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The allocation date cannot precede the unit''s record date.';
  END IF;
  IF v_size > v_cap THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The unit''s capacity is below the household size on the application.';
  END IF;
  IF NEW.statcode IN ('RSV','OCC') AND v_ustat <> 'AVL' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The unit is not Available.';
  END IF;

  IF EXISTS (SELECT 1 FROM allocations a
              WHERE a.unit_no = NEW.unit_no
                AND a.allocdt < COALESCE(NEW.enddate, '9999-12-31')
                AND COALESCE(a.enddate, '9999-12-31') > NEW.allocdt) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'This unit already has an allocation in that period; the earlier one must end first.';
  END IF;
  IF EXISTS (SELECT 1 FROM allocations a
              WHERE a.app_no = NEW.app_no
                AND a.allocdt < COALESCE(NEW.enddate, '9999-12-31')
                AND COALESCE(a.enddate, '9999-12-31') > NEW.allocdt) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'This application already holds a unit in that period.';
  END IF;
END$$

CREATE TRIGGER trg_allocations_bu BEFORE UPDATE ON allocations FOR EACH ROW
BEGIN
  DECLARE v_decdate DATE;
  DECLARE v_recdate DATE;

  IF NEW.alloc_no <> OLD.alloc_no OR NEW.app_no <> OLD.app_no OR NEW.unit_no <> OLD.unit_no THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Allocation, application and unit references cannot be changed. Delete an erroneous allocation and create the correct one.';
  END IF;
  IF NEW.statcode <> OLD.statcode AND NOT (
       (OLD.statcode = 'RSV' AND NEW.statcode IN ('OCC','CAN'))
    OR (OLD.statcode = 'OCC' AND NEW.statcode = 'END')) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'That allocation state change is not permitted.';
  END IF;
  IF OLD.statcode IN ('END','CAN') AND (
       NEW.allocdt <> OLD.allocdt
    OR NEW.enddate IS NULL OR NEW.enddate <> OLD.enddate
    OR (OLD.moveindt IS NULL AND NEW.moveindt IS NOT NULL)
    OR (OLD.moveindt IS NOT NULL AND (NEW.moveindt IS NULL OR NEW.moveindt <> OLD.moveindt))) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Dates of an ended or canceled allocation are kept as history and cannot be edited.';
  END IF;
  IF NEW.allocdt > CURDATE() OR NEW.moveindt > CURDATE() OR NEW.enddate > CURDATE() THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Allocation, move-in and end dates cannot be in the future.';
  END IF;

  IF NEW.allocdt <> OLD.allocdt THEN
    SELECT decdate INTO v_decdate FROM applications WHERE app_no = NEW.app_no;
    SELECT recdate INTO v_recdate FROM housingunits WHERE unit_no = NEW.unit_no;
    IF NEW.allocdt < v_decdate OR NEW.allocdt < v_recdate THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The allocation date cannot precede the approval date or the unit''s record date.';
    END IF;
    IF EXISTS (SELECT 1 FROM allocations a
                WHERE a.alloc_no <> NEW.alloc_no
                  AND (a.unit_no = NEW.unit_no OR a.app_no = NEW.app_no)
                  AND a.allocdt < COALESCE(NEW.enddate, '9999-12-31')
                  AND COALESCE(a.enddate, '9999-12-31') > NEW.allocdt) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The corrected date overlaps another allocation of this unit or application.';
    END IF;
  END IF;
END$$

CREATE PROCEDURE sp_unit_create(
    IN p_unit_no VARCHAR(20), IN p_projcode VARCHAR(12), IN p_address VARCHAR(200),
    IN p_typecode VARCHAR(3), IN p_floorar DECIMAL(7,2),
    IN p_capacity SMALLINT, IN p_recdate DATE, IN p_statcode VARCHAR(3))
BEGIN
  IF EXISTS (SELECT 1 FROM housingunits WHERE unit_no = TRIM(p_unit_no)) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'That unit reference is already registered.';
  END IF;
  INSERT INTO housingunits (unit_no, projcode, address, typecode,
                            floorar, capacity, statcode, recdate)
  VALUES (TRIM(p_unit_no), p_projcode, TRIM(p_address), p_typecode,
          p_floorar, p_capacity, COALESCE(p_statcode, 'AVL'), p_recdate);
END$$

CREATE PROCEDURE sp_unit_read(IN p_unit_no VARCHAR(20))
BEGIN
  SELECT h.unit_no, h.projcode, p.projname, h.address, p.brgycode, b.brgyname,
         h.typecode, t.typename, h.floorar, h.capacity, h.statcode, s.statname, h.recdate
    FROM housingunits h
    JOIN projects  p ON p.projcode = h.projcode
    JOIN barangays b ON b.brgycode = p.brgycode
    JOIN unittypes t ON t.typecode = h.typecode
    JOIN unitstats s ON s.statcode = h.statcode
   WHERE h.unit_no = p_unit_no;

  SELECT al.alloc_no, al.app_no, ap.hh_no, hh.rep_last, hh.rep_frst,
         al.allocdt, al.moveindt, al.enddate, st.statname, al.remarks
    FROM allocations al
    JOIN applications ap ON ap.app_no = al.app_no
    JOIN households   hh ON hh.hh_no  = ap.hh_no
    JOIN allocstats   st ON st.statcode = al.statcode
   WHERE al.unit_no = p_unit_no
   ORDER BY al.allocdt DESC, al.alloc_no DESC;
END$$

CREATE PROCEDURE sp_unit_update(
    IN p_unit_no VARCHAR(20),
    IN p_projcode VARCHAR(12), IN p_address VARCHAR(200),
    IN p_typecode VARCHAR(3), IN p_floorar DECIMAL(7,2), IN p_capacity SMALLINT,
    IN p_recdate DATE, IN p_statcode VARCHAR(3),
    IN p_old_projcode VARCHAR(12), IN p_old_address VARCHAR(200),
    IN p_old_typecode VARCHAR(3), IN p_old_floorar DECIMAL(7,2), IN p_old_capacity SMALLINT,
    IN p_old_recdate DATE, IN p_old_statcode VARCHAR(3))
BEGIN
  IF p_statcode IN ('RSV','OCC') AND p_statcode <> p_old_statcode THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Reserved and Occupied are set only through the allocation procedures.';
  END IF;

  UPDATE housingunits
     SET projcode = p_projcode, address = TRIM(p_address),
         typecode = p_typecode, floorar = p_floorar, capacity = p_capacity,
         recdate = p_recdate, statcode = p_statcode
   WHERE unit_no  = p_unit_no
     AND projcode = p_old_projcode AND address  = p_old_address
     AND typecode = p_old_typecode
     AND floorar  = p_old_floorar  AND capacity = p_old_capacity
     AND recdate  = p_old_recdate  AND statcode = p_old_statcode;

  -- ROW_COUNT() is 0 when the row matched but nothing changed (saving without edits), so only
  -- treat it as a stale save if the row no longer has the values staff opened.
  IF ROW_COUNT() = 0 AND NOT EXISTS (SELECT 1 FROM housingunits
        WHERE unit_no  = p_unit_no
          AND projcode = p_old_projcode AND address  = p_old_address
          AND typecode = p_old_typecode
          AND floorar  = p_old_floorar  AND capacity = p_old_capacity
          AND recdate  = p_old_recdate  AND statcode = p_old_statcode) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Another user changed or deleted this unit after you opened it. Reload it and try again.';
  END IF;
END$$

CREATE PROCEDURE sp_unit_delete(IN p_unit_no VARCHAR(20))
BEGIN
  IF EXISTS (SELECT 1 FROM allocations WHERE unit_no = p_unit_no) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'This unit has allocation history and cannot be deleted. Set it to Retired instead.';
  END IF;
  DELETE FROM housingunits WHERE unit_no = p_unit_no;
  IF ROW_COUNT() = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'This unit no longer exists.';
  END IF;
END$$

CREATE PROCEDURE sp_unit_search(
    IN p_unit_no VARCHAR(20), IN p_project VARCHAR(100), IN p_brgy VARCHAR(100),
    IN p_typecode VARCHAR(3), IN p_min_capacity SMALLINT, IN p_statcode VARCHAR(3))
BEGIN
  SELECT h.unit_no, h.projcode, p.projname, h.address, b.brgyname,
         t.typename, h.floorar, h.capacity, s.statname, h.recdate
    FROM housingunits h
    JOIN projects  p ON p.projcode = h.projcode
    JOIN barangays b ON b.brgycode = p.brgycode
    JOIN unittypes t ON t.typecode = h.typecode
    JOIN unitstats s ON s.statcode = h.statcode
   WHERE (p_unit_no      IS NULL OR h.unit_no LIKE CONCAT(p_unit_no, '%'))
     AND (p_project      IS NULL OR h.projcode = p_project OR p.projname LIKE CONCAT('%', p_project, '%'))
     AND (p_brgy         IS NULL OR p.brgycode = p_brgy    OR b.brgyname LIKE CONCAT('%', p_brgy, '%'))
     AND (p_typecode     IS NULL OR h.typecode = p_typecode)
     AND (p_min_capacity IS NULL OR h.capacity >= p_min_capacity)
     AND (p_statcode     IS NULL OR h.statcode = p_statcode)
   ORDER BY p.projname, h.unit_no;
END$$

CREATE PROCEDURE sp_alloc_reserve(
    IN p_alloc_no VARCHAR(20), IN p_app_no VARCHAR(20), IN p_unit_no VARCHAR(20),
    IN p_allocdt DATE, IN p_remarks VARCHAR(500))
BEGIN
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
  START TRANSACTION;

  IF EXISTS (SELECT 1 FROM allocations WHERE alloc_no = TRIM(p_alloc_no)) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'That allocation reference already exists.';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM placementapps WHERE app_no = p_app_no) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only placement applications can be allocated a unit.';
  END IF;

  INSERT INTO allocations (alloc_no, app_no, unit_no, allocdt, statcode, remarks)
  VALUES (TRIM(p_alloc_no), p_app_no, p_unit_no, p_allocdt, 'RSV', p_remarks);

  UPDATE housingunits SET statcode = 'RSV'
   WHERE unit_no = p_unit_no AND statcode = 'AVL';
  IF ROW_COUNT() = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The unit is no longer Available. Choose another unit.';
  END IF;

  COMMIT;
END$$

CREATE PROCEDURE sp_alloc_read(IN p_alloc_no VARCHAR(20))
BEGIN
  SELECT al.alloc_no, al.app_no, ap.hh_no, hh.rep_last, hh.rep_frst, ap.hhsize,
         al.unit_no, p.projname, h.capacity, al.allocdt, al.moveindt, al.enddate,
         al.statcode, st.statname, al.remarks
    FROM allocations al
    JOIN applications ap ON ap.app_no   = al.app_no
    JOIN households   hh ON hh.hh_no    = ap.hh_no
    JOIN housingunits h  ON h.unit_no   = al.unit_no
    JOIN projects     p  ON p.projcode  = h.projcode
    JOIN allocstats   st ON st.statcode = al.statcode
   WHERE al.alloc_no = p_alloc_no;
END$$

CREATE PROCEDURE sp_alloc_movein(IN p_alloc_no VARCHAR(20), IN p_moveindt DATE,
                                 IN p_remarks VARCHAR(500))
BEGIN
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
  START TRANSACTION;

  UPDATE allocations SET statcode = 'OCC', moveindt = p_moveindt,
                         remarks = COALESCE(p_remarks, remarks)
   WHERE alloc_no = p_alloc_no AND statcode = 'RSV';
  IF ROW_COUNT() = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'This allocation is no longer Reserved. Reload it and try again.';
  END IF;

  UPDATE housingunits SET statcode = 'OCC'
   WHERE unit_no = (SELECT unit_no FROM allocations WHERE alloc_no = p_alloc_no);

  COMMIT;
END$$

CREATE PROCEDURE sp_alloc_end(IN p_alloc_no VARCHAR(20), IN p_enddate DATE,
                              IN p_remarks VARCHAR(500))
BEGIN
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
  START TRANSACTION;

  UPDATE allocations SET statcode = 'END', enddate = p_enddate,
                         remarks = COALESCE(p_remarks, remarks)
   WHERE alloc_no = p_alloc_no AND statcode = 'OCC';
  IF ROW_COUNT() = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'This allocation is no longer Occupied. Reload it and try again.';
  END IF;

  UPDATE housingunits SET statcode = 'AVL'
   WHERE unit_no = (SELECT unit_no FROM allocations WHERE alloc_no = p_alloc_no);

  COMMIT;
END$$

CREATE PROCEDURE sp_alloc_cancel(IN p_alloc_no VARCHAR(20), IN p_enddate DATE,
                                 IN p_remarks VARCHAR(500))
BEGIN
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
  START TRANSACTION;

  UPDATE allocations SET statcode = 'CAN', enddate = p_enddate,
                         remarks = COALESCE(p_remarks, remarks)
   WHERE alloc_no = p_alloc_no AND statcode = 'RSV';
  IF ROW_COUNT() = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'This allocation is no longer Reserved. Reload it and try again.';
  END IF;

  UPDATE housingunits SET statcode = 'AVL'
   WHERE unit_no = (SELECT unit_no FROM allocations WHERE alloc_no = p_alloc_no);

  COMMIT;
END$$

CREATE PROCEDURE sp_alloc_correct(
    IN p_alloc_no VARCHAR(20),
    IN p_old_allocdt DATE, IN p_old_moveindt DATE,
    IN p_new_allocdt DATE, IN p_new_moveindt DATE, IN p_remarks VARCHAR(500))
BEGIN
  UPDATE allocations SET allocdt = p_new_allocdt, moveindt = p_new_moveindt, remarks = p_remarks
   WHERE alloc_no = p_alloc_no
     AND statcode IN ('RSV','OCC')
     AND allocdt = p_old_allocdt
     AND (moveindt = p_old_moveindt OR (moveindt IS NULL AND p_old_moveindt IS NULL));
  -- ROW_COUNT() is 0 when the row matched but nothing changed (saving without edits), so only
  -- treat it as a stale save if the row no longer has the values staff opened.
  IF ROW_COUNT() = 0 AND NOT EXISTS (SELECT 1 FROM allocations
        WHERE alloc_no = p_alloc_no
          AND statcode IN ('RSV','OCC')
          AND allocdt = p_old_allocdt
          AND (moveindt = p_old_moveindt OR (moveindt IS NULL AND p_old_moveindt IS NULL))) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'This allocation was changed or closed after you opened it. Reload it and try again.';
  END IF;
END$$

CREATE PROCEDURE sp_alloc_delete_erroneous(IN p_alloc_no VARCHAR(20), IN p_confirm_erroneous BOOLEAN)
BEGIN
  DECLARE v_unit VARCHAR(20) DEFAULT NULL;
  DECLARE v_stat VARCHAR(3)  DEFAULT NULL;
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;

  IF p_confirm_erroneous IS NULL OR p_confirm_erroneous = FALSE THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Confirm the allocation was entered in error. Use End or Cancel for a real move-out or canceled reservation.';
  END IF;

  START TRANSACTION;
  SELECT unit_no, statcode INTO v_unit, v_stat FROM allocations WHERE alloc_no = p_alloc_no;
  IF v_unit IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'This allocation no longer exists.';
  END IF;

  DELETE FROM allocations WHERE alloc_no = p_alloc_no;
  IF v_stat IN ('RSV','OCC') THEN
    UPDATE housingunits SET statcode = 'AVL' WHERE unit_no = v_unit;
  END IF;
  COMMIT;
END$$

CREATE PROCEDURE sp_alloc_search(
    IN p_alloc_no VARCHAR(20), IN p_app_no VARCHAR(20), IN p_hh_no VARCHAR(16),
    IN p_unit_no VARCHAR(20), IN p_from DATE, IN p_to DATE, IN p_statcode VARCHAR(3))
BEGIN
  IF p_from IS NOT NULL AND p_to IS NOT NULL AND p_from > p_to THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The first date must be no later than the last date.';
  END IF;
  SELECT al.alloc_no, al.app_no, ap.hh_no,
         CONCAT(hh.rep_last, ', ', hh.rep_frst) AS representative,
         al.unit_no, al.allocdt, al.moveindt, al.enddate, st.statname
    FROM allocations al
    JOIN applications ap ON ap.app_no   = al.app_no
    JOIN households   hh ON hh.hh_no    = ap.hh_no
    JOIN allocstats   st ON st.statcode = al.statcode
   WHERE (p_alloc_no IS NULL OR al.alloc_no = p_alloc_no)
     AND (p_app_no   IS NULL OR al.app_no   = p_app_no)
     AND (p_hh_no    IS NULL OR ap.hh_no    = p_hh_no)
     AND (p_unit_no  IS NULL OR al.unit_no  = p_unit_no)
     AND (p_from     IS NULL OR al.allocdt >= p_from)
     AND (p_to       IS NULL OR al.allocdt <= p_to)
     AND (p_statcode IS NULL OR al.statcode = p_statcode)
   ORDER BY al.allocdt DESC, al.alloc_no DESC;
END$$

CREATE PROCEDURE sp_alloc_eligible_apps()
BEGIN
  SELECT ap.app_no, ap.hh_no, CONCAT(hh.rep_last, ', ', hh.rep_frst) AS representative,
         ap.hhsize, ap.decdate, pl.needby
    FROM applications ap
    JOIN placementapps pl ON pl.app_no = ap.app_no
    JOIN households    hh ON hh.hh_no  = ap.hh_no
   WHERE ap.statcode = 'APR'
     AND NOT EXISTS (SELECT 1 FROM allocations al
                      WHERE al.app_no = ap.app_no AND al.statcode IN ('RSV','OCC'))
   ORDER BY ap.decdate, ap.app_no;
END$$

CREATE PROCEDURE sp_alloc_eligible_units(IN p_app_no VARCHAR(20))
BEGIN
  SELECT h.unit_no, p.projname, h.address, t.typename, h.floorar, h.capacity
    FROM housingunits h
    JOIN projects  p ON p.projcode = h.projcode
    JOIN unittypes t ON t.typecode = h.typecode
    JOIN applications ap ON ap.app_no = p_app_no
   WHERE h.statcode = 'AVL'
     AND h.capacity >= ap.hhsize
   ORDER BY p.projname, h.unit_no;
END$$

CREATE PROCEDURE sp_report2_unit_allocation_activity(
    IN p_from DATE, IN p_to DATE, IN p_unit_no VARCHAR(20), IN p_projcode VARCHAR(12),
    IN p_typecode VARCHAR(3), IN p_alloc_stat VARCHAR(3), IN p_min_count INT)
BEGIN
  IF p_from IS NULL OR p_to IS NULL OR p_from > p_to THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Enter both dates, with the first no later than the last.';
  END IF;
  IF p_min_count IS NULL OR p_min_count < 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The minimum allocation count must be a whole number of 0 or more.';
  END IF;
  SELECT h.unit_no, h.projcode, p.projname, t.typename, s.statname AS current_unit_state,
         COUNT(al.alloc_no)        AS allocation_count,
         COUNT(DISTINCT al.app_no) AS distinct_applications,
         MIN(al.allocdt)           AS first_allocation,
         MAX(al.allocdt)           AS last_allocation
    FROM housingunits h
    JOIN projects  p ON p.projcode = h.projcode
    JOIN unittypes t ON t.typecode = h.typecode
    JOIN unitstats s ON s.statcode = h.statcode
    LEFT JOIN allocations al
           ON al.unit_no = h.unit_no
          AND al.allocdt >= p_from AND al.allocdt <= p_to
          AND (p_alloc_stat IS NULL OR al.statcode = p_alloc_stat)
   WHERE h.recdate <= p_to
     AND (p_unit_no  IS NULL OR h.unit_no  = p_unit_no)
     AND (p_projcode IS NULL OR h.projcode = p_projcode)
     AND (p_typecode IS NULL OR h.typecode = p_typecode)
   GROUP BY h.unit_no, h.projcode, p.projname, t.typename, s.statname
  HAVING COUNT(al.alloc_no) >= p_min_count
   ORDER BY allocation_count DESC, h.unit_no;
END$$

CREATE PROCEDURE sp_household_check(
    IN p_rep_last VARCHAR(80), IN p_rep_frst VARCHAR(100), IN p_address VARCHAR(200),
    IN p_brgycode VARCHAR(12), IN p_hhsize SMALLINT,
    IN p_income DECIMAL(12,2), IN p_incdate DATE)
BEGIN
  IF COALESCE(TRIM(p_rep_last), '') = '' OR COALESCE(TRIM(p_rep_frst), '') = '' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Enter the representative''s family name and given name.';
  END IF;
  IF COALESCE(TRIM(p_address), '') = '' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Enter the household address.';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM barangays WHERE brgycode = p_brgycode) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Choose a recognized barangay.';
  END IF;
  IF p_hhsize IS NULL OR p_hhsize <= 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Household size must be a whole number greater than 0.';
  END IF;
  IF p_income < 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Income cannot be negative.';
  END IF;
  IF (p_income IS NULL) <> (p_incdate IS NULL) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Enter income and income date together, or leave both blank.';
  END IF;
END$$

CREATE PROCEDURE sp_household_matches(
    IN p_rep_last VARCHAR(80), IN p_rep_frst VARCHAR(100), IN p_address VARCHAR(200),
    IN p_phone VARCHAR(30))
BEGIN
  SELECT h.hh_no, h.rep_last, h.rep_frst, h.address, h.brgycode, b.brgyname, h.phone
    FROM households h
    JOIN barangays b ON b.brgycode = h.brgycode
   WHERE (h.rep_last = TRIM(p_rep_last) AND h.rep_frst = TRIM(p_rep_frst))
      OR h.address = TRIM(p_address)
      OR h.phone = NULLIF(TRIM(p_phone), '')
   ORDER BY h.hh_no;
END$$

CREATE PROCEDURE sp_household_create(
    IN p_hh_no VARCHAR(16), IN p_rep_last VARCHAR(80), IN p_rep_frst VARCHAR(100),
    IN p_address VARCHAR(200), IN p_brgycode VARCHAR(12), IN p_hhsize SMALLINT,
    IN p_income DECIMAL(12,2), IN p_incdate DATE, IN p_phone VARCHAR(30),
    IN p_regdate DATE,
    IN p_confirm_new BOOLEAN)
BEGIN
  IF COALESCE(TRIM(p_hh_no), '') = '' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Enter the household reference.';
  END IF;
  IF EXISTS (SELECT 1 FROM households WHERE hh_no = TRIM(p_hh_no)) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'That household reference is already registered.';
  END IF;
  IF p_regdate IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Enter the registration date.';
  END IF;
  CALL sp_household_check(p_rep_last, p_rep_frst, p_address, p_brgycode,
                          p_hhsize, p_income, p_incdate);
  IF p_confirm_new IS NOT TRUE AND EXISTS (SELECT 1 FROM households
        WHERE (rep_last = TRIM(p_rep_last) AND rep_frst = TRIM(p_rep_frst))
           OR address = TRIM(p_address)
           OR phone = NULLIF(TRIM(p_phone), '')) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Possible matching households found. Review them, then confirm this is a new household.';
  END IF;

  INSERT INTO households (hh_no, rep_last, rep_frst, address, brgycode,
                          hhsize, income, incdate, phone, regdate)
  VALUES (TRIM(p_hh_no), TRIM(p_rep_last), TRIM(p_rep_frst), TRIM(p_address), p_brgycode,
          p_hhsize, p_income, p_incdate, NULLIF(TRIM(p_phone), ''), p_regdate);
END$$

CREATE PROCEDURE sp_household_read(IN p_hh_no VARCHAR(16))
BEGIN
  SELECT h.hh_no, h.rep_last, h.rep_frst, h.address, h.brgycode, b.brgyname,
         h.hhsize, h.income, h.incdate, h.phone, h.regdate
    FROM households h
    JOIN barangays b ON b.brgycode = h.brgycode
   WHERE h.hh_no = p_hh_no;

  SELECT a.app_no, a.appdate, a.aidtype, a.statcode, s.statname, a.decdate
    FROM applications a
    JOIN appstats s ON s.statcode = a.statcode
   WHERE a.hh_no = p_hh_no
   ORDER BY a.appdate, a.app_no;
END$$

CREATE PROCEDURE sp_household_update(
    IN p_hh_no VARCHAR(16),
    IN p_rep_last VARCHAR(80), IN p_rep_frst VARCHAR(100), IN p_address VARCHAR(200),
    IN p_brgycode VARCHAR(12), IN p_hhsize SMALLINT, IN p_income DECIMAL(12,2),
    IN p_incdate DATE, IN p_phone VARCHAR(30),
    IN p_old_rep_last VARCHAR(80), IN p_old_rep_frst VARCHAR(100), IN p_old_address VARCHAR(200),
    IN p_old_brgycode VARCHAR(12), IN p_old_hhsize SMALLINT, IN p_old_income DECIMAL(12,2),
    IN p_old_incdate DATE, IN p_old_phone VARCHAR(30))
BEGIN
  DECLARE v_same INT DEFAULT 0;
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;

  CALL sp_household_check(p_rep_last, p_rep_frst, p_address, p_brgycode,
                          p_hhsize, p_income, p_incdate);
  START TRANSACTION;

  SELECT COUNT(*) INTO v_same
    FROM households
   WHERE hh_no = p_hh_no
     AND CAST(rep_last AS BINARY) <=> CAST(p_old_rep_last AS BINARY)
     AND CAST(rep_frst AS BINARY) <=> CAST(p_old_rep_frst AS BINARY)
     AND CAST(address  AS BINARY) <=> CAST(p_old_address  AS BINARY)
     AND brgycode <=> p_old_brgycode
     AND hhsize   <=> p_old_hhsize
     AND income   <=> p_old_income
     AND incdate  <=> p_old_incdate
     AND CAST(phone AS BINARY) <=> CAST(p_old_phone AS BINARY)
     FOR UPDATE;
  IF v_same = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Another user changed or deleted this household after you opened it. Reload it and try again.';
  END IF;

  UPDATE households
     SET rep_last = TRIM(p_rep_last), rep_frst = TRIM(p_rep_frst), address = TRIM(p_address),
         brgycode = p_brgycode, hhsize = p_hhsize, income = p_income, incdate = p_incdate,
         phone = NULLIF(TRIM(p_phone), '')
   WHERE hh_no = p_hh_no;

  COMMIT;
END$$

CREATE PROCEDURE sp_household_delete(IN p_hh_no VARCHAR(16), IN p_confirm_erroneous BOOLEAN)
BEGIN
  IF p_confirm_erroneous IS NOT TRUE THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Confirm that this registration was entered in error.';
  END IF;
  IF EXISTS (SELECT 1 FROM applications WHERE hh_no = p_hh_no) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'This household has applications and cannot be deleted.';
  END IF;
  DELETE FROM households WHERE hh_no = p_hh_no;
  IF ROW_COUNT() = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'This household no longer exists.';
  END IF;
END$$

CREATE PROCEDURE sp_household_search(IN p_keyword VARCHAR(200))
BEGIN
  SET p_keyword = COALESCE(TRIM(p_keyword), '');
  SELECT h.hh_no, h.rep_last, h.rep_frst, h.address, h.brgycode, b.brgyname,
         h.hhsize, h.income, h.incdate, h.phone, h.regdate
    FROM households h
    JOIN barangays b ON b.brgycode = h.brgycode
   WHERE p_keyword = ''
      OR LOCATE(p_keyword, h.hh_no)    > 0
      OR LOCATE(p_keyword, h.rep_last) > 0
      OR LOCATE(p_keyword, h.rep_frst) > 0
      OR LOCATE(p_keyword, h.address)  > 0
      OR LOCATE(p_keyword, h.brgycode) > 0
      OR LOCATE(p_keyword, b.brgyname) > 0
      OR LOCATE(p_keyword, h.phone)    > 0
   ORDER BY h.rep_last, h.rep_frst, h.hh_no;
END$$

CREATE PROCEDURE sp_report1_household_participation(
    IN p_from DATE, IN p_to DATE, IN p_hh_no VARCHAR(16), IN p_rep_last VARCHAR(80),
    IN p_brgycode VARCHAR(12), IN p_aidtype VARCHAR(20), IN p_min_count INT)
BEGIN
  IF p_from IS NULL OR p_to IS NULL OR p_from > p_to THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Enter both dates, with the first no later than the last.';
  END IF;
  IF p_min_count IS NULL OR p_min_count < 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The minimum application count must be a whole number of 0 or more.';
  END IF;
  SET p_hh_no    = NULLIF(TRIM(p_hh_no), '');
  SET p_rep_last = NULLIF(TRIM(p_rep_last), '');
  SET p_brgycode = NULLIF(TRIM(p_brgycode), '');
  SET p_aidtype  = NULLIF(TRIM(p_aidtype), '');
  IF p_aidtype NOT IN ('HousingPlacement', 'HomeRepair') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The stream must be HousingPlacement or HomeRepair.';
  END IF;

  SELECT h.hh_no, h.rep_last, h.rep_frst, h.brgycode, b.brgyname,
         COUNT(a.app_no)           AS application_count,
         COUNT(DISTINCT a.aidtype) AS stream_count
    FROM households h
    JOIN barangays b ON b.brgycode = h.brgycode
    LEFT JOIN applications a
           ON a.hh_no = h.hh_no
          AND a.appdate >= p_from AND a.appdate <= p_to
          AND (p_aidtype IS NULL OR a.aidtype = p_aidtype)
   WHERE h.regdate <= p_to
     AND (p_hh_no    IS NULL OR h.hh_no = p_hh_no)
     AND (p_rep_last IS NULL OR LOCATE(p_rep_last, h.rep_last) > 0)
     AND (p_brgycode IS NULL OR h.brgycode = p_brgycode)
   GROUP BY h.hh_no, h.rep_last, h.rep_frst, h.brgycode, b.brgyname
  HAVING COUNT(a.app_no) >= p_min_count
   ORDER BY application_count DESC, h.hh_no;
END$$

CREATE PROCEDURE sp_application_check(
    IN p_hh_no VARCHAR(16), IN p_appdate DATE, IN p_aidtype VARCHAR(20),
    IN p_hhsize SMALLINT, IN p_income DECIMAL(12,2), IN p_incdate DATE,
    IN p_brgycode VARCHAR(12),
    IN p_fromaddr VARCHAR(200), IN p_needby DATE,
    IN p_propref VARCHAR(60), IN p_workdesc VARCHAR(500))
BEGIN
  DECLARE v_reg DATE DEFAULT NULL;

  SELECT regdate INTO v_reg FROM households WHERE hh_no = p_hh_no;
  IF v_reg IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Choose an existing registered household.';
  END IF;
  IF p_appdate IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Enter the application date.';
  END IF;
  IF p_appdate < v_reg THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The application date cannot be earlier than the household registration date.';
  END IF;
  IF p_appdate > CURDATE() THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The application date cannot be in the future.';
  END IF;
  IF p_aidtype IS NULL OR p_aidtype NOT IN ('HousingPlacement', 'HomeRepair') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The stream must be HousingPlacement or HomeRepair.';
  END IF;
  IF p_hhsize IS NULL OR p_hhsize <= 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Household size must be a whole number greater than 0.';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM barangays WHERE brgycode = p_brgycode) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Choose a recognized barangay.';
  END IF;
  IF p_income < 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Income cannot be negative.';
  END IF;
  IF (p_income IS NULL) <> (p_incdate IS NULL) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Enter income and income date together, or leave both blank.';
  END IF;
  IF p_incdate > CURDATE() THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The income date cannot be in the future.';
  END IF;

  IF p_aidtype = 'HousingPlacement' THEN
    IF COALESCE(TRIM(p_fromaddr), '') = '' OR p_needby IS NULL THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'A placement request needs the originating address and the requested placement date.';
    END IF;
    IF COALESCE(TRIM(p_propref), '') <> '' OR COALESCE(TRIM(p_workdesc), '') <> '' THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Repair details must be blank for a placement request.';
    END IF;
  ELSE
    IF COALESCE(TRIM(p_propref), '') = '' OR COALESCE(TRIM(p_workdesc), '') = '' THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'A repair request needs the property reference and the work description.';
    END IF;
    IF COALESCE(TRIM(p_fromaddr), '') <> '' OR p_needby IS NOT NULL THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Placement details must be blank for a repair request.';
    END IF;
  END IF;
END$$

CREATE PROCEDURE sp_application_create(
    IN p_app_no VARCHAR(20), IN p_hh_no VARCHAR(16), IN p_appdate DATE,
    IN p_aidtype VARCHAR(20), IN p_hhsize SMALLINT,
    IN p_income DECIMAL(12,2), IN p_incdate DATE, IN p_brgycode VARCHAR(12),
    IN p_fromaddr VARCHAR(200), IN p_needby DATE,
    IN p_propref VARCHAR(60), IN p_workdesc VARCHAR(500))
BEGIN
  DECLARE v_no VARCHAR(20);
  DECLARE v_n  INT DEFAULT 0;
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; DO RELEASE_LOCK('g12_app_no'); RESIGNAL; END;

  CALL sp_application_check(p_hh_no, p_appdate, p_aidtype, p_hhsize, p_income,
                            p_incdate, p_brgycode, p_fromaddr, p_needby, p_propref, p_workdesc);

  IF GET_LOCK('g12_app_no', 10) <> 1 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Another application is being numbered. Try again.';
  END IF;

  START TRANSACTION;

  IF COALESCE(TRIM(p_app_no), '') = '' THEN
    SELECT COALESCE(MAX(CAST(SUBSTRING_INDEX(app_no, '-', -1) AS UNSIGNED)), 0) + 1
      INTO v_n FROM applications;
    SET v_no = CONCAT('HA-', YEAR(p_appdate), '-', LPAD(v_n, 5, '0'));
  ELSE
    SET v_no = TRIM(p_app_no);
    IF EXISTS (SELECT 1 FROM applications WHERE app_no = v_no) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'That application reference already exists.';
    END IF;
  END IF;

  INSERT INTO applications (app_no, hh_no, appdate, aidtype, statcode, decdate,
                            hhsize, income, incdate, brgycode)
  VALUES (v_no, p_hh_no, p_appdate, p_aidtype, 'SUB', NULL,
          p_hhsize, p_income, p_incdate, p_brgycode);

  IF p_aidtype = 'HousingPlacement' THEN
    INSERT INTO placementapps (app_no, fromaddr, needby)
    VALUES (v_no, TRIM(p_fromaddr), p_needby);
  ELSE
    INSERT INTO repairapps (app_no, propref, workdesc)
    VALUES (v_no, TRIM(p_propref), TRIM(p_workdesc));
  END IF;

  COMMIT;
  DO RELEASE_LOCK('g12_app_no');
  SELECT v_no AS app_no;
END$$

CREATE PROCEDURE sp_application_read(IN p_app_no VARCHAR(20))
BEGIN
  SELECT a.app_no, a.hh_no, h.rep_last, h.rep_frst, a.appdate, a.aidtype,
         a.statcode, s.statname, a.decdate,
         a.hhsize, a.income, a.incdate, a.brgycode, b.brgyname,
         p.fromaddr, p.needby, r.propref, r.workdesc
    FROM applications a
    JOIN households h ON h.hh_no    = a.hh_no
    JOIN barangays  b ON b.brgycode = a.brgycode
    JOIN appstats   s ON s.statcode = a.statcode
    LEFT JOIN placementapps p ON p.app_no = a.app_no
    LEFT JOIN repairapps    r ON r.app_no = a.app_no
   WHERE a.app_no = p_app_no;

  SELECT al.alloc_no, al.unit_no, al.allocdt, st.statname, al.moveindt, al.enddate
    FROM allocations al
    JOIN allocstats st ON st.statcode = al.statcode
   WHERE al.app_no = p_app_no
   ORDER BY al.allocdt DESC, al.alloc_no DESC;

  SELECT rl.rel_no, rl.reldate, pu.purpname, rl.reltype,
         c.amount, pm.modename, c.payref,
         i.itemname, k.qty, i.measure
    FROM releases rl
    JOIN purposes pu ON pu.purpcode = rl.purpcode
    LEFT JOIN cashreleases   c  ON c.rel_no    = rl.rel_no
    LEFT JOIN paymodes       pm ON pm.modecode = c.modecode
    LEFT JOIN inkindreleases k  ON k.rel_no    = rl.rel_no
    LEFT JOIN items          i  ON i.itemcode  = k.itemcode
   WHERE rl.app_no = p_app_no
   ORDER BY rl.reldate DESC, rl.rel_no DESC;
END$$

CREATE PROCEDURE sp_application_update(
    IN p_app_no VARCHAR(20),
    IN p_appdate DATE, IN p_hhsize SMALLINT, IN p_income DECIMAL(12,2),
    IN p_incdate DATE, IN p_brgycode VARCHAR(12),
    IN p_fromaddr VARCHAR(200), IN p_needby DATE,
    IN p_propref VARCHAR(60), IN p_workdesc VARCHAR(500),
    IN p_old_appdate DATE, IN p_old_hhsize SMALLINT, IN p_old_income DECIMAL(12,2),
    IN p_old_incdate DATE, IN p_old_brgycode VARCHAR(12),
    IN p_old_fromaddr VARCHAR(200), IN p_old_needby DATE,
    IN p_old_propref VARCHAR(60), IN p_old_workdesc VARCHAR(500))
BEGIN
  DECLARE v_hh   VARCHAR(16) DEFAULT NULL;
  DECLARE v_type VARCHAR(20) DEFAULT NULL;
  DECLARE v_dec  DATE        DEFAULT NULL;
  DECLARE v_same INT         DEFAULT 0;
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;

  START TRANSACTION;

  SELECT hh_no, aidtype, decdate INTO v_hh, v_type, v_dec
    FROM applications
   WHERE app_no   = p_app_no
     AND appdate  <=> p_old_appdate
     AND hhsize   <=> p_old_hhsize
     AND income   <=> p_old_income
     AND incdate  <=> p_old_incdate
     AND brgycode <=> p_old_brgycode
     FOR UPDATE;
  IF v_type IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Another user changed or deleted this application after you opened it. Reload it and try again.';
  END IF;

  IF v_type = 'HousingPlacement' THEN
    SELECT COUNT(*) INTO v_same FROM placementapps
     WHERE app_no = p_app_no
       AND CAST(fromaddr AS BINARY) <=> CAST(p_old_fromaddr AS BINARY)
       AND needby <=> p_old_needby
       FOR UPDATE;
  ELSE
    SELECT COUNT(*) INTO v_same FROM repairapps
     WHERE app_no = p_app_no
       AND CAST(propref  AS BINARY) <=> CAST(p_old_propref  AS BINARY)
       AND CAST(workdesc AS BINARY) <=> CAST(p_old_workdesc AS BINARY)
       FOR UPDATE;
  END IF;
  IF v_same = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Another user changed this application after you opened it. Reload it and try again.';
  END IF;

  CALL sp_application_check(v_hh, p_appdate, v_type, p_hhsize, p_income,
                            p_incdate, p_brgycode, p_fromaddr, p_needby, p_propref, p_workdesc);

  IF v_dec IS NOT NULL AND p_appdate > v_dec THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The application date cannot be later than its decision date.';
  END IF;

  IF (NOT (p_appdate <=> p_old_appdate) OR NOT (p_hhsize <=> p_old_hhsize)
      OR NOT (p_income <=> p_old_income) OR NOT (p_incdate <=> p_old_incdate)
      OR NOT (p_brgycode <=> p_old_brgycode))
     AND (EXISTS (SELECT 1 FROM allocations WHERE app_no = p_app_no)
          OR EXISTS (SELECT 1 FROM releases WHERE app_no = p_app_no)) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Allocations or releases depend on this application, so its date and application-time household facts cannot be changed. Only the request details may be corrected.';
  END IF;

  UPDATE applications
     SET appdate = p_appdate, hhsize = p_hhsize, income = p_income,
         incdate = p_incdate, brgycode = p_brgycode
   WHERE app_no = p_app_no;

  IF v_type = 'HousingPlacement' THEN
    UPDATE placementapps SET fromaddr = TRIM(p_fromaddr), needby = p_needby
     WHERE app_no = p_app_no;
  ELSE
    UPDATE repairapps SET propref = TRIM(p_propref), workdesc = TRIM(p_workdesc)
     WHERE app_no = p_app_no;
  END IF;

  COMMIT;
END$$

CREATE PROCEDURE sp_application_decide(
    IN p_app_no VARCHAR(20), IN p_new_statcode VARCHAR(3), IN p_decdate DATE,
    IN p_old_statcode VARCHAR(3), IN p_old_decdate DATE)
BEGIN
  DECLARE v_appdate DATE DEFAULT NULL;
  DECLARE v_decided BOOLEAN;
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;

  IF NOT EXISTS (SELECT 1 FROM appstats WHERE statcode = p_new_statcode AND active = 1) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Choose a recognized application state.';
  END IF;
  IF p_new_statcode = p_old_statcode THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The application already has that state.';
  END IF;
  SET v_decided = p_new_statcode IN ('APR', 'REJ');

  START TRANSACTION;

  SELECT appdate INTO v_appdate
    FROM applications
   WHERE app_no  = p_app_no
     AND statcode = p_old_statcode
     AND decdate <=> p_old_decdate
     FOR UPDATE;
  IF v_appdate IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Another user changed or deleted this application after you opened it. Reload it and try again.';
  END IF;

  IF v_decided THEN
    IF p_decdate IS NULL THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Approved and Rejected applications need a decision date.';
    END IF;
    IF p_decdate < v_appdate THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The decision date cannot be earlier than the application date.';
    END IF;
    IF p_decdate > CURDATE() THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The decision date cannot be in the future.';
    END IF;
  END IF;

  IF EXISTS (SELECT 1 FROM allocations WHERE app_no = p_app_no)
     OR EXISTS (SELECT 1 FROM releases WHERE app_no = p_app_no) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Allocations or releases depend on this application, so its state cannot be changed.';
  END IF;

  UPDATE applications
     SET statcode = p_new_statcode,
         decdate  = IF(v_decided, p_decdate, NULL)
   WHERE app_no = p_app_no;

  COMMIT;
END$$

CREATE PROCEDURE sp_application_delete(IN p_app_no VARCHAR(20), IN p_confirm_erroneous BOOLEAN)
BEGIN
  DECLARE v_found INT DEFAULT 0;
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;

  IF p_confirm_erroneous IS NOT TRUE THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Confirm that this application was entered in error.';
  END IF;

  START TRANSACTION;

  SELECT COUNT(*) INTO v_found FROM applications WHERE app_no = p_app_no FOR UPDATE;
  IF v_found = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'This application no longer exists.';
  END IF;
  IF EXISTS (SELECT 1 FROM allocations WHERE app_no = p_app_no)
     OR EXISTS (SELECT 1 FROM releases WHERE app_no = p_app_no) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'This application has allocations or releases and cannot be deleted.';
  END IF;

  DELETE FROM placementapps WHERE app_no = p_app_no;
  DELETE FROM repairapps    WHERE app_no = p_app_no;
  DELETE FROM applications  WHERE app_no = p_app_no;

  COMMIT;
END$$

CREATE PROCEDURE sp_application_search(
    IN p_app_no VARCHAR(20), IN p_hh_no VARCHAR(16), IN p_rep_name VARCHAR(100),
    IN p_date_basis VARCHAR(3), IN p_from DATE, IN p_to DATE,
    IN p_aidtype VARCHAR(20), IN p_brgycode VARCHAR(12), IN p_statcode VARCHAR(3))
BEGIN
  SET p_app_no   = NULLIF(TRIM(p_app_no), '');
  SET p_hh_no    = NULLIF(TRIM(p_hh_no), '');
  SET p_rep_name = NULLIF(TRIM(p_rep_name), '');
  SET p_aidtype  = NULLIF(TRIM(p_aidtype), '');
  SET p_brgycode = NULLIF(TRIM(p_brgycode), '');
  SET p_statcode = NULLIF(TRIM(p_statcode), '');
  SET p_date_basis = COALESCE(NULLIF(TRIM(p_date_basis), ''), 'APP');

  IF p_date_basis NOT IN ('APP', 'DEC') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The date basis must be APP (application date) or DEC (decision date).';
  END IF;
  IF p_from IS NOT NULL AND p_to IS NOT NULL AND p_from > p_to THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The first date must be no later than the last date.';
  END IF;
  IF p_aidtype NOT IN ('HousingPlacement', 'HomeRepair') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The stream must be HousingPlacement or HomeRepair.';
  END IF;

  SELECT a.app_no, a.hh_no, CONCAT(h.rep_last, ', ', h.rep_frst) AS representative,
         a.appdate, a.aidtype, a.hhsize, a.brgycode, b.brgyname,
         s.statname, a.decdate
    FROM applications a
    JOIN households h ON h.hh_no    = a.hh_no
    JOIN barangays  b ON b.brgycode = a.brgycode
    JOIN appstats   s ON s.statcode = a.statcode
   WHERE (p_app_no   IS NULL OR LOCATE(p_app_no, a.app_no) > 0)
     AND (p_hh_no    IS NULL OR LOCATE(p_hh_no, a.hh_no)   > 0)
     AND (p_rep_name IS NULL OR LOCATE(p_rep_name, h.rep_last) > 0
                             OR LOCATE(p_rep_name, h.rep_frst) > 0)
     AND (p_from IS NULL OR IF(p_date_basis = 'DEC', a.decdate, a.appdate) >= p_from)
     AND (p_to   IS NULL OR IF(p_date_basis = 'DEC', a.decdate, a.appdate) <= p_to)
     AND (p_aidtype  IS NULL OR a.aidtype  = p_aidtype)
     AND (p_brgycode IS NULL OR a.brgycode = p_brgycode)
     AND (p_statcode IS NULL OR a.statcode = p_statcode)
   ORDER BY a.appdate DESC, a.app_no;
END$$

CREATE PROCEDURE sp_report3_applications_by_locality(
    IN p_from DATE, IN p_to DATE, IN p_brgycode VARCHAR(12), IN p_aidtype VARCHAR(20),
    IN p_statcode VARCHAR(3), IN p_min_count INT)
BEGIN
  IF p_from IS NULL OR p_to IS NULL OR p_from > p_to THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Enter both dates, with the first no later than the last.';
  END IF;
  IF p_min_count IS NULL OR p_min_count < 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The minimum application count must be a whole number of 0 or more.';
  END IF;
  SET p_brgycode = NULLIF(TRIM(p_brgycode), '');
  SET p_aidtype  = NULLIF(TRIM(p_aidtype), '');
  SET p_statcode = NULLIF(TRIM(p_statcode), '');
  IF p_aidtype NOT IN ('HousingPlacement', 'HomeRepair') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The stream must be HousingPlacement or HomeRepair.';
  END IF;

  SELECT a.brgycode, b.brgyname, a.aidtype, s.statname,
         COUNT(*)                AS application_count,
         COUNT(DISTINCT a.hh_no) AS household_count
    FROM applications a
    JOIN barangays b ON b.brgycode = a.brgycode
    JOIN appstats  s ON s.statcode = a.statcode
   WHERE a.appdate >= p_from AND a.appdate <= p_to
     AND (p_brgycode IS NULL OR a.brgycode = p_brgycode)
     AND (p_aidtype  IS NULL OR a.aidtype  = p_aidtype)
     AND (p_statcode IS NULL OR a.statcode = p_statcode)
   GROUP BY a.brgycode, b.brgyname, a.aidtype, s.statname
  HAVING COUNT(*) >= p_min_count
   ORDER BY application_count DESC, a.brgycode, CAST(a.aidtype AS CHAR), s.statname;
END$$

CREATE TRIGGER trg_cashreleases_bu BEFORE UPDATE ON cashreleases FOR EACH ROW
BEGIN
  IF NEW.rel_no <> OLD.rel_no THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The release reference cannot be changed.';
  END IF;
END$$

CREATE TRIGGER trg_inkindreleases_bu BEFORE UPDATE ON inkindreleases FOR EACH ROW
BEGIN
  IF NEW.rel_no <> OLD.rel_no THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The release reference cannot be changed.';
  END IF;
  IF NEW.itemcode <> OLD.itemcode THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The item on a saved in-kind release cannot be changed. Delete the erroneous entry and record a new one.';
  END IF;
END$$

CREATE PROCEDURE sp_release_check_app(IN p_app_no VARCHAR(20))
BEGIN
  DECLARE v_stat VARCHAR(3);
  SELECT statcode INTO v_stat FROM applications WHERE app_no = p_app_no;
  IF v_stat IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'That application reference does not exist.';
  END IF;
  IF v_stat <> 'APR' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only an approved application can receive a release.';
  END IF;
END$$

CREATE PROCEDURE sp_release_create_cash(
    IN p_rel_no VARCHAR(24), IN p_app_no VARCHAR(20), IN p_reldate DATE,
    IN p_purpcode VARCHAR(3), IN p_amount DECIMAL(12,2), IN p_modecode VARCHAR(3),
    IN p_payref VARCHAR(60), IN p_remarks VARCHAR(500))
BEGIN
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
  START TRANSACTION;

  IF EXISTS (SELECT 1 FROM releases WHERE rel_no = TRIM(p_rel_no)) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'That release reference already exists.';
  END IF;
  CALL sp_release_check_app(p_app_no);

  INSERT INTO releases (rel_no, app_no, reldate, purpcode, reltype, remarks)
  VALUES (TRIM(p_rel_no), p_app_no, p_reldate, p_purpcode, 'Cash', p_remarks);

  INSERT INTO cashreleases (rel_no, amount, modecode, payref)
  VALUES (TRIM(p_rel_no), p_amount, p_modecode, TRIM(p_payref));

  COMMIT;
END$$

CREATE PROCEDURE sp_release_create_inkind(
    IN p_rel_no VARCHAR(24), IN p_app_no VARCHAR(20), IN p_reldate DATE,
    IN p_purpcode VARCHAR(3), IN p_itemcode VARCHAR(16), IN p_qty DECIMAL(10,2),
    IN p_remarks VARCHAR(500))
BEGIN
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
  START TRANSACTION;

  IF EXISTS (SELECT 1 FROM releases WHERE rel_no = TRIM(p_rel_no)) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'That release reference already exists.';
  END IF;
  CALL sp_release_check_app(p_app_no);
  IF NOT EXISTS (SELECT 1 FROM items WHERE itemcode = p_itemcode) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Choose a recognized item from the catalog.';
  END IF;

  INSERT INTO releases (rel_no, app_no, reldate, purpcode, reltype, remarks)
  VALUES (TRIM(p_rel_no), p_app_no, p_reldate, p_purpcode, 'InKind', p_remarks);

  INSERT INTO inkindreleases (rel_no, itemcode, qty)
  VALUES (TRIM(p_rel_no), p_itemcode, p_qty);

  COMMIT;
END$$

CREATE PROCEDURE sp_release_read(IN p_rel_no VARCHAR(24))
BEGIN
  SELECT r.rel_no, r.app_no, ap.hh_no,
         CONCAT(hh.rep_last, ', ', hh.rep_frst) AS representative,
         r.reldate, r.purpcode, p.purpname, r.reltype, r.remarks
    FROM releases r
    JOIN applications ap ON ap.app_no   = r.app_no
    JOIN households   hh ON hh.hh_no    = ap.hh_no
    JOIN purposes     p  ON p.purpcode  = r.purpcode
   WHERE r.rel_no = p_rel_no;

  SELECT cr.amount, cr.modecode, pm.modename, cr.payref
    FROM cashreleases cr
    JOIN paymodes pm ON pm.modecode = cr.modecode
   WHERE cr.rel_no = p_rel_no;

  SELECT ik.itemcode, i.itemname, ik.qty, i.measure
    FROM inkindreleases ik
    JOIN items i ON i.itemcode = ik.itemcode
   WHERE ik.rel_no = p_rel_no;
END$$

CREATE PROCEDURE sp_release_correct(
    IN p_rel_no VARCHAR(24),
    IN p_new_reldate DATE, IN p_new_purpcode VARCHAR(3), IN p_new_remarks VARCHAR(500),
    IN p_new_amount DECIMAL(12,2), IN p_new_modecode VARCHAR(3), IN p_new_payref VARCHAR(60),
    IN p_new_qty DECIMAL(10,2),
    IN p_old_reldate DATE, IN p_old_purpcode VARCHAR(3),
    IN p_old_remarks VARCHAR(500),
    IN p_old_amount DECIMAL(12,2), IN p_old_modecode VARCHAR(3), IN p_old_payref VARCHAR(60),
    IN p_old_qty DECIMAL(10,2))
BEGIN
  DECLARE v_type   VARCHAR(10);
  DECLARE v_same   INT DEFAULT 0;
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
  START TRANSACTION;

  SELECT reltype INTO v_type FROM releases WHERE rel_no = p_rel_no FOR UPDATE;
  IF v_type IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'This release no longer exists.';
  END IF;

  SELECT COUNT(*) INTO v_same
    FROM releases
   WHERE rel_no = p_rel_no
     AND reldate  <=> p_old_reldate
     AND purpcode <=> p_old_purpcode
     AND CAST(remarks AS BINARY) <=> CAST(p_old_remarks AS BINARY);
  IF v_same = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Another user changed or deleted this release after you opened it. Reload it and try again.';
  END IF;

  UPDATE releases
     SET reldate = p_new_reldate, purpcode = p_new_purpcode,
         remarks = p_new_remarks
   WHERE rel_no = p_rel_no;

  IF v_type = 'Cash' THEN
    UPDATE cashreleases
       SET amount = p_new_amount, modecode = p_new_modecode, payref = TRIM(p_new_payref)
     WHERE rel_no = p_rel_no
       AND amount   <=> p_old_amount
       AND modecode <=> p_old_modecode
       AND CAST(payref AS BINARY) <=> CAST(p_old_payref AS BINARY);
    -- 0 rows can also mean the cash details were saved unchanged; only refuse if they differ from what staff opened
    IF ROW_COUNT() = 0 AND NOT EXISTS (SELECT 1 FROM cashreleases
          WHERE rel_no = p_rel_no
            AND amount   <=> p_old_amount
            AND modecode <=> p_old_modecode
            AND CAST(payref AS BINARY) <=> CAST(p_old_payref AS BINARY)) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The cash details were changed after you opened this release. Reload it and try again.';
    END IF;
  ELSE
    UPDATE inkindreleases
       SET qty = p_new_qty
     WHERE rel_no = p_rel_no
       AND qty <=> p_old_qty;
    -- 0 rows can also mean the quantity was saved unchanged
    IF ROW_COUNT() = 0 AND NOT EXISTS (SELECT 1 FROM inkindreleases
          WHERE rel_no = p_rel_no AND qty <=> p_old_qty) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The item details were changed after you opened this release. Reload it and try again.';
    END IF;
  END IF;

  COMMIT;
END$$

CREATE PROCEDURE sp_release_delete_erroneous(IN p_rel_no VARCHAR(24), IN p_confirm_erroneous BOOLEAN)
BEGIN
  DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;

  IF p_confirm_erroneous IS NOT TRUE THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Confirm that this entry did not represent a valid completed distribution.';
  END IF;

  START TRANSACTION;

  DELETE FROM cashreleases   WHERE rel_no = p_rel_no;
  DELETE FROM inkindreleases WHERE rel_no = p_rel_no;
  DELETE FROM releases       WHERE rel_no = p_rel_no;
  IF ROW_COUNT() = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'This release no longer exists.';
  END IF;

  COMMIT;
END$$

CREATE PROCEDURE sp_release_search(
    IN p_rel_no VARCHAR(24), IN p_app_no VARCHAR(20), IN p_hh_no VARCHAR(16),
    IN p_from DATE, IN p_to DATE, IN p_purpcode VARCHAR(3), IN p_reltype VARCHAR(10),
    IN p_modecode VARCHAR(3), IN p_payref VARCHAR(60), IN p_itemcode VARCHAR(16))
BEGIN
  IF p_from IS NOT NULL AND p_to IS NOT NULL AND p_from > p_to THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The first date must be no later than the last date.';
  END IF;
  IF p_reltype IS NOT NULL AND p_reltype NOT IN ('Cash','InKind') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The form must be Cash or InKind.';
  END IF;
  SELECT r.rel_no, r.app_no, ap.hh_no,
         CONCAT(hh.rep_last, ', ', hh.rep_frst) AS representative,
         r.reldate, p.purpname,
         r.reltype,
         CASE WHEN r.reltype = 'Cash'
              THEN CONCAT(FORMAT(cr.amount, 2), ' / ', pm.modename)
              ELSE CONCAT(ik.qty, ' ', i.measure, ' / ', i.itemname)
         END AS details
    FROM releases r
    JOIN applications ap ON ap.app_no   = r.app_no
    JOIN households   hh ON hh.hh_no    = ap.hh_no
    JOIN purposes     p  ON p.purpcode  = r.purpcode
    LEFT JOIN cashreleases   cr ON cr.rel_no   = r.rel_no
    LEFT JOIN paymodes       pm ON pm.modecode = cr.modecode
    LEFT JOIN inkindreleases ik ON ik.rel_no   = r.rel_no
    LEFT JOIN items          i  ON i.itemcode  = ik.itemcode
   WHERE (p_rel_no   IS NULL OR r.rel_no LIKE CONCAT('%', p_rel_no, '%'))
     AND (p_app_no   IS NULL OR r.app_no = p_app_no)
     AND (p_hh_no    IS NULL OR ap.hh_no = p_hh_no)
     AND (p_from     IS NULL OR r.reldate >= p_from)
     AND (p_to       IS NULL OR r.reldate <= p_to)
     AND (p_purpcode IS NULL OR r.purpcode = p_purpcode)
     AND (p_reltype  IS NULL OR r.reltype  = p_reltype)
     AND (p_modecode IS NULL OR cr.modecode = p_modecode)
     AND (p_payref   IS NULL OR cr.payref LIKE CONCAT('%', p_payref, '%'))
     AND (p_itemcode IS NULL OR ik.itemcode = p_itemcode)
   ORDER BY r.reldate DESC, r.rel_no;
END$$

CREATE PROCEDURE sp_release_applications(IN p_keyword VARCHAR(200))
BEGIN
  SELECT ap.app_no, ap.hh_no,
         CONCAT(hh.rep_last, ', ', hh.rep_frst) AS representative,
         ap.aidtype, ap.decdate, s.statname
    FROM applications ap
    JOIN households hh ON hh.hh_no = ap.hh_no
    JOIN appstats   s  ON s.statcode = ap.statcode
   WHERE ap.statcode = 'APR'
     AND (p_keyword IS NULL OR LOCATE(p_keyword, ap.app_no) > 0
          OR LOCATE(p_keyword, hh.rep_last) > 0 OR LOCATE(p_keyword, hh.rep_frst) > 0)
   ORDER BY ap.decdate DESC, ap.app_no;
END$$

CREATE PROCEDURE sp_release_purposes()
BEGIN
  SELECT purpcode, purpname FROM purposes WHERE active = 1 ORDER BY purpname;
END$$

CREATE PROCEDURE sp_release_paymodes()
BEGIN
  SELECT modecode, modename FROM paymodes WHERE active = 1 ORDER BY modename;
END$$

CREATE PROCEDURE sp_release_items(IN p_keyword VARCHAR(120))
BEGIN
  SELECT itemcode, itemname, measure
    FROM items
   WHERE p_keyword IS NULL OR LOCATE(p_keyword, itemname) > 0
   ORDER BY itemname;
END$$

CREATE PROCEDURE sp_report4_cash_releases(
    IN p_from DATE, IN p_to DATE, IN p_aidtype VARCHAR(20), IN p_purpcode VARCHAR(3),
    IN p_modecode VARCHAR(3), IN p_brgycode VARCHAR(12), IN p_min_total DECIMAL(14,2))
BEGIN
  IF p_from IS NULL OR p_to IS NULL OR p_from > p_to THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Enter both release dates, with the first no later than the last.';
  END IF;
  IF p_min_total IS NULL OR p_min_total < 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The minimum total pesos must be 0 or more.';
  END IF;
  SET p_aidtype  = NULLIF(TRIM(p_aidtype), '');
  SET p_purpcode = NULLIF(TRIM(p_purpcode), '');
  SET p_modecode = NULLIF(TRIM(p_modecode), '');
  SET p_brgycode = NULLIF(TRIM(p_brgycode), '');
  IF p_aidtype IS NOT NULL AND p_aidtype NOT IN ('HousingPlacement', 'HomeRepair') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The stream must be HousingPlacement or HomeRepair.';
  END IF;

  SELECT 'Report 4: Recorded Cash Releases by Assistance Stream, Purpose, and Method'
                                       AS title,
         'Member 4'                    AS member_owner,
         p_from                        AS date_from,
         p_to                          AS date_to,
         'Actual release date'         AS date_basis,
         COALESCE(p_aidtype,  'All streams')    AS filter_stream,
         COALESCE(p_purpcode, 'All purposes')   AS filter_purpose,
         COALESCE(p_modecode, 'All methods')    AS filter_method,
         COALESCE(p_brgycode, 'All barangays')  AS filter_brgy,
         p_min_total                   AS applicable_minimum_pesos;

  SELECT ap.aidtype                    AS assistance_stream,
         r.purpcode, p.purpname,
         cr.modecode, pm.modename      AS payment_method,
         COUNT(r.rel_no)               AS cash_release_count,
         COUNT(DISTINCT r.app_no)      AS distinct_applications,
         COUNT(DISTINCT ap.hh_no)      AS distinct_households,
         SUM(cr.amount)                AS total_released_pesos
    FROM releases r
    JOIN cashreleases cr ON cr.rel_no  = r.rel_no
    JOIN applications ap ON ap.app_no  = r.app_no
    JOIN purposes     p  ON p.purpcode = r.purpcode
    JOIN paymodes     pm ON pm.modecode = cr.modecode
   WHERE r.reltype = 'Cash'
     AND r.reldate >= p_from AND r.reldate <= p_to
     AND (p_aidtype  IS NULL OR ap.aidtype  = p_aidtype)
     AND (p_purpcode IS NULL OR r.purpcode = p_purpcode)
     AND (p_modecode IS NULL OR cr.modecode = p_modecode)
     AND (p_brgycode IS NULL OR ap.brgycode = p_brgycode)
   GROUP BY ap.aidtype, r.purpcode, p.purpname, cr.modecode, pm.modename
  HAVING SUM(cr.amount) >= p_min_total
   ORDER BY total_released_pesos DESC, ap.aidtype, r.purpcode, cr.modecode;
END$$

-- Shared label maintenance (barangay, project and item names are stored once and shared)

-- Corrects the shared barangay name in one place, so every record that uses the code shows the fixed name.
-- The code itself never changes. p_old_name is the name staff saw; if it changed since, the save is refused.
CREATE PROCEDURE sp_barangay_rename(IN p_code VARCHAR(12), IN p_old_name VARCHAR(100), IN p_new_name VARCHAR(100))
BEGIN
  DECLARE v_new VARCHAR(100);
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  SET v_new = TRIM(p_new_name);
  IF v_new IS NULL OR v_new = '' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The new barangay name cannot be blank.';
  END IF;
  IF CAST(v_new AS BINARY) = CAST(p_old_name AS BINARY) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The new name is the same as the current name.';
  END IF;

  START TRANSACTION;
  IF EXISTS (SELECT 1 FROM barangays WHERE brgyname = v_new AND brgycode <> p_code) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Another barangay code already uses this name.';
  END IF;
  UPDATE barangays SET brgyname = v_new
   WHERE brgycode = p_code
     AND CAST(brgyname AS BINARY) = CAST(p_old_name AS BINARY);
  IF ROW_COUNT() = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'This barangay was changed or deleted after you opened it. Reload it and try again.';
  END IF;
  COMMIT;
END$$

-- Corrects the shared project name in one place, so every record that uses the code shows the fixed name.
-- The code itself never changes. p_old_name is the name staff saw; if it changed since, the save is refused.
CREATE PROCEDURE sp_project_rename(IN p_code VARCHAR(12), IN p_old_name VARCHAR(100), IN p_new_name VARCHAR(100))
BEGIN
  DECLARE v_new VARCHAR(100);
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  SET v_new = TRIM(p_new_name);
  IF v_new IS NULL OR v_new = '' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The new project name cannot be blank.';
  END IF;
  IF CAST(v_new AS BINARY) = CAST(p_old_name AS BINARY) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The new name is the same as the current name.';
  END IF;

  START TRANSACTION;
  IF EXISTS (SELECT 1 FROM projects WHERE projname = v_new AND projcode <> p_code) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Another project code already uses this name.';
  END IF;
  UPDATE projects SET projname = v_new
   WHERE projcode = p_code
     AND CAST(projname AS BINARY) = CAST(p_old_name AS BINARY);
  IF ROW_COUNT() = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'This project was changed or deleted after you opened it. Reload it and try again.';
  END IF;
  COMMIT;
END$$

-- Corrects the shared item name in one place, so every record that uses the code shows the fixed name.
-- The code itself never changes. p_old_name is the name staff saw; if it changed since, the save is refused.
CREATE PROCEDURE sp_item_rename(IN p_code VARCHAR(16), IN p_old_name VARCHAR(120), IN p_new_name VARCHAR(120))
BEGIN
  DECLARE v_new VARCHAR(120);
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  SET v_new = TRIM(p_new_name);
  IF v_new IS NULL OR v_new = '' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The new item name cannot be blank.';
  END IF;
  IF CAST(v_new AS BINARY) = CAST(p_old_name AS BINARY) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The new name is the same as the current name.';
  END IF;

  START TRANSACTION;
  IF EXISTS (SELECT 1 FROM items WHERE itemname = v_new AND itemcode <> p_code) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Another item code already uses this name.';
  END IF;
  UPDATE items SET itemname = v_new
   WHERE itemcode = p_code
     AND CAST(itemname AS BINARY) = CAST(p_old_name AS BINARY);
  IF ROW_COUNT() = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'This item was changed or deleted after you opened it. Reload it and try again.';
  END IF;
  COMMIT;
END$$

DELIMITER ;

-- Role: only accounts given g12_staff can use the system. Deletes and other protected
-- changes go through the procedures (no direct DELETE on the tables), so their rules always apply.
DROP ROLE IF EXISTS g12_staff, g12_supervisor;   -- g12_supervisor only existed in an older version
CREATE ROLE g12_staff;

GRANT SELECT, INSERT, UPDATE ON G12_houseaid.* TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_unit_create TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_unit_read TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_unit_update TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_unit_search TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_alloc_eligible_apps TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_alloc_eligible_units TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_alloc_reserve TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_alloc_movein TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_alloc_end TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_alloc_cancel TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_alloc_correct TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_alloc_read TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_alloc_search TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_report2_unit_allocation_activity TO g12_staff;

GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_household_matches TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_household_create TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_household_read TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_household_update TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_household_search TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_report1_household_participation TO g12_staff;

GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_application_create TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_application_read TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_application_update TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_application_decide TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_application_search TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_report3_applications_by_locality TO g12_staff;

GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_release_check_app TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_release_applications TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_release_purposes TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_release_paymodes TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_release_items TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_release_create_cash TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_release_create_inkind TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_release_read TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_release_correct TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_release_search TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_report4_cash_releases TO g12_staff;

GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_barangay_rename TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_project_rename TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_item_rename TO g12_staff;

GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_unit_delete TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_alloc_delete_erroneous TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_household_delete TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_application_delete TO g12_staff;
GRANT EXECUTE ON PROCEDURE G12_houseaid.sp_release_delete_erroneous TO g12_staff;


-- DEMO LOGIN ACCOUNT -------------------------------------------------------
-- The app asks for a MySQL username and password at startup.
-- Change the password (or make your own accounts with the g12_staff role) for real use.
--   staff / Staff#2026   -> g12_staff
DROP USER IF EXISTS 'staff'@'localhost', 'supervisor'@'localhost';   -- supervisor: older version

CREATE USER 'staff'@'localhost' IDENTIFIED BY 'Staff#2026';
GRANT g12_staff TO 'staff'@'localhost';
SET DEFAULT ROLE ALL TO 'staff'@'localhost';
