// Step 1: Clean up old exploratory visits (keep VF-000065, VF-000066, VF-000067, VF-000068)
Set<String> keepNames = new Set<String>{'VF-000065', 'VF-000066', 'VF-000067', 'VF-000068'};
List<Visit_Form__c> toDelete = [SELECT Id, Name FROM Visit_Form__c WHERE Name NOT IN :keepNames];
if (!toDelete.isEmpty()) {
    delete toDelete;
    System.debug('Deleted ' + toDelete.size() + ' old exploratory visits.');
}

// Step 2: Fetch Sales User and Team Lead Demo
User salesUser = [SELECT Id FROM User WHERE Username = 'testsales@tsi.com' LIMIT 1];
User teamLead = [SELECT Id FROM User WHERE Username LIKE 'teamlead%' LIMIT 1];

// Step 3: Insert Indonesian Accounts with accurate coordinates in Jakarta/Surabaya/Bali/etc.
List<Account> accountsToInsert = new List<Account>{
    new Account(
        Name = 'PT Bank Mandiri (Persero) Tbk',
        BillingStreet = 'Jl. Jenderal Gatot Subroto Kav. 36-38, Senayan',
        BillingCity = 'Jakarta Selatan',
        BillingState = 'DKI Jakarta',
        BillingPostalCode = '12190',
        BillingCountry = 'Indonesia',
        BillingLatitude = -6.2297,
        BillingLongitude = 106.8167,
        Location_Source__c = 'Located'
    ),
    new Account(
        Name = 'PT Telekomunikasi Seluler (Telkomsel)',
        BillingStreet = 'The Telkom Hub, Jl. Jend. Gatot Subroto Kav. 52',
        BillingCity = 'Jakarta Selatan',
        BillingState = 'DKI Jakarta',
        BillingPostalCode = '12710',
        BillingCountry = 'Indonesia',
        BillingLatitude = -6.2384,
        BillingLongitude = 106.8286,
        Location_Source__c = 'Located'
    ),
    new Account(
        Name = 'PT Astra International Tbk',
        BillingStreet = 'Menara Astra, Jl. Jend. Sudirman Kav. 5-6',
        BillingCity = 'Jakarta Pusat',
        BillingState = 'DKI Jakarta',
        BillingPostalCode = '10220',
        BillingCountry = 'Indonesia',
        BillingLatitude = -6.2088,
        BillingLongitude = 106.8227,
        Location_Source__c = 'Located'
    ),
    new Account(
        Name = 'PT Bank Central Asia Tbk (BCA)',
        BillingStreet = 'Menara BCA, Grand Indonesia, Jl. M.H. Thamrin No. 1',
        BillingCity = 'Jakarta Pusat',
        BillingState = 'DKI Jakarta',
        BillingPostalCode = '10310',
        BillingCountry = 'Indonesia',
        BillingLatitude = -6.1952,
        BillingLongitude = 106.8221,
        Location_Source__c = 'Located'
    ),
    new Account(
        Name = 'PT Indofood Sukses Makmur Tbk',
        BillingStreet = 'Sudirman Plaza, Indofood Tower, Jl. Jend. Sudirman Kav. 76-78',
        BillingCity = 'Jakarta Selatan',
        BillingState = 'DKI Jakarta',
        BillingPostalCode = '12910',
        BillingCountry = 'Indonesia',
        BillingLatitude = -6.2120,
        BillingLongitude = 106.8228,
        Location_Source__c = 'Located'
    ),
    new Account(
        Name = 'PT Kalbe Farma Tbk',
        BillingStreet = 'Jl. Letjen Suprapto Kav. 4, Cempaka Putih',
        BillingCity = 'Jakarta Pusat',
        BillingState = 'DKI Jakarta',
        BillingPostalCode = '10510',
        BillingCountry = 'Indonesia',
        BillingLatitude = -6.1783,
        BillingLongitude = 106.8689,
        Location_Source__c = 'Located'
    ),
    new Account(
        Name = 'PT Semen Indonesia (Persero) Tbk',
        BillingStreet = 'South Quarter Tower A, Jl. R.A. Kartini Kav. 8, Cilandak',
        BillingCity = 'Jakarta Selatan',
        BillingState = 'DKI Jakarta',
        BillingPostalCode = '12430',
        BillingCountry = 'Indonesia',
        BillingLatitude = -6.2917,
        BillingLongitude = 106.7865,
        Location_Source__c = 'Located'
    ),
    new Account(
        Name = 'PT Gudang Garam Tbk',
        BillingStreet = 'Jl. Jend. A. Yani No. 79, Cempaka Putih',
        BillingCity = 'Jakarta Pusat',
        BillingState = 'DKI Jakarta',
        BillingPostalCode = '10510',
        BillingCountry = 'Indonesia',
        BillingLatitude = -6.1772,
        BillingLongitude = 106.8744,
        Location_Source__c = 'Located'
    ),
    new Account(
        Name = 'PT Bank Pembangunan Daerah Bali (BPD Bali)',
        BillingStreet = 'Jl. Raya Puputan Niti Mandala, Renon',
        BillingCity = 'Denpasar',
        BillingState = 'Bali',
        BillingPostalCode = '80235',
        BillingCountry = 'Indonesia',
        BillingLatitude = -8.6725,
        BillingLongitude = 115.2341,
        Location_Source__c = 'Located'
    ),
    new Account(
        Name = 'PT Surya Citra Media (SCM) Tbk',
        BillingStreet = 'SCTV Tower, Senayan City, Jl. Asia Afrika Lot 19',
        BillingCity = 'Jakarta Pusat',
        BillingState = 'DKI Jakarta',
        BillingPostalCode = '10270',
        BillingCountry = 'Indonesia',
        BillingLatitude = -6.2269,
        BillingLongitude = 106.7975,
        Location_Source__c = 'Located'
    ),
    new Account(
        Name = 'PT Pupuk Indonesia (Persero)',
        BillingStreet = 'Jl. Wijaya I No. 63, Kebayoran Baru',
        BillingCity = 'Jakarta Selatan',
        BillingState = 'DKI Jakarta',
        BillingPostalCode = '12170',
        BillingCountry = 'Indonesia',
        BillingLatitude = -6.2425,
        BillingLongitude = 106.8092,
        Location_Source__c = 'Located'
    ),
    new Account(
        Name = 'PT Sinarmas Land Tbk',
        BillingStreet = 'Sinar Mas Land Plaza, BSD City, Jl. Grand Boulevard',
        BillingCity = 'Tangerang Selatan',
        BillingState = 'Banten',
        BillingPostalCode = '15345',
        BillingCountry = 'Indonesia',
        BillingLatitude = -6.3015,
        BillingLongitude = 106.6534,
        Location_Source__c = 'Located'
    ),
    new Account(
        Name = 'PT Unilever Indonesia Tbk',
        BillingStreet = 'Grha Unilever, BSD Green Office Park Kav. 3',
        BillingCity = 'Tangerang',
        BillingState = 'Banten',
        BillingPostalCode = '15345',
        BillingCountry = 'Indonesia',
        BillingLatitude = -6.3039,
        BillingLongitude = 106.6521,
        Location_Source__c = 'Located'
    ),
    new Account(
        Name = 'PT Paragon Technology and Innovation',
        BillingStreet = 'Jl. Swadarma Raya No. 58, Ulujami, Pesanggrahan',
        BillingCity = 'Jakarta Selatan',
        BillingState = 'DKI Jakarta',
        BillingPostalCode = '12250',
        BillingCountry = 'Indonesia',
        BillingLatitude = -6.2302,
        BillingLongitude = 106.7644,
        Location_Source__c = 'Located'
    ),
    new Account(
        Name = 'PT Garuda Indonesia (Persero) Tbk',
        BillingStreet = 'Gedung Manajemen Garuda Indonesia, Bandara Soekarno-Hatta',
        BillingCity = 'Tangerang',
        BillingState = 'Banten',
        BillingPostalCode = '19120',
        BillingCountry = 'Indonesia',
        BillingLatitude = -6.1264,
        BillingLongitude = 106.6548,
        Location_Source__c = 'Located'
    ),
    new Account(
        Name = 'PT Pertamina Patra Niaga',
        BillingStreet = 'Wisma Tugu II, Jl. H.R. Rasuna Said Kav. C7-9, Kuningan',
        BillingCity = 'Jakarta Selatan',
        BillingState = 'DKI Jakarta',
        BillingPostalCode = '12920',
        BillingCountry = 'Indonesia',
        BillingLatitude = -6.2162,
        BillingLongitude = 106.8302,
        Location_Source__c = 'Located'
    )
};
insert accountsToInsert;
System.debug('Inserted ' + accountsToInsert.size() + ' Indonesian Accounts.');

// Step 4: Insert Indonesian Contacts linked to Accounts
List<Contact> contactsToInsert = new List<Contact>{
    new Contact(AccountId = accountsToInsert[0].Id, FirstName = 'Bambang', LastName = 'Suryono', Title = 'VP Human Capital', Email = 'bambang.suryono@bankmandiri.co.id', MobilePhone = '081234567890'),
    new Contact(AccountId = accountsToInsert[1].Id, FirstName = 'Dewi', LastName = 'Lestari', Title = 'Head of Employee Engagement', Email = 'dewi.lestari@telkomsel.co.id', MobilePhone = '081198765432'),
    new Contact(AccountId = accountsToInsert[2].Id, FirstName = 'Hendra', LastName = 'Wijaya', Title = 'Corporate Secretary Manager', Email = 'hendra.wijaya@astra.co.id', MobilePhone = '081345678901'),
    new Contact(AccountId = accountsToInsert[3].Id, FirstName = 'Siti', LastName = 'Nurhaliza', Title = 'Talent Development Lead', Email = 'siti.nurhaliza@bca.co.id', MobilePhone = '081567890123'),
    new Contact(AccountId = accountsToInsert[4].Id, FirstName = 'Budi', LastName = 'Santoso', Title = 'Procurement Lead', Email = 'budi.santoso@indofood.co.id', MobilePhone = '081789012345'),
    new Contact(AccountId = accountsToInsert[5].Id, FirstName = 'Aditya', LastName = 'Pratama', Title = 'Corporate HR Director', Email = 'aditya.pratama@kalbe.co.id', MobilePhone = '081890123456'),
    new Contact(AccountId = accountsToInsert[6].Id, FirstName = 'Eko', LastName = 'Prasetyo', Title = 'General Affairs Manager', Email = 'eko.prasetyo@sig.id', MobilePhone = '081234567891'),
    new Contact(AccountId = accountsToInsert[7].Id, FirstName = 'Tri', LastName = 'Wahyuni', Title = 'Event & Sponsorship Lead', Email = 'tri.wahyuni@gudanggaram.com', MobilePhone = '081345678902'),
    new Contact(AccountId = accountsToInsert[8].Id, FirstName = 'Agus', LastName = 'Setiawan', Title = 'Head of Corporate Welfare', Email = 'agus.setiawan@bpdbali.co.id', MobilePhone = '081567890124'),
    new Contact(AccountId = accountsToInsert[9].Id, FirstName = 'Maya', LastName = 'Anggraini', Title = 'Head of Corporate Events', Email = 'maya.anggraini@scm.co.id', MobilePhone = '081789012346'),
    new Contact(AccountId = accountsToInsert[10].Id, FirstName = 'Dwi', LastName = 'Cahyono', Title = 'Industrial Relations Specialist', Email = 'dwi.cahyono@pupuk-indonesia.com', MobilePhone = '081890123457'),
    new Contact(AccountId = accountsToInsert[11].Id, FirstName = 'Ratna', LastName = 'Sari', Title = 'Head of Internal Communication', Email = 'ratna.sari@sinarmasland.com', MobilePhone = '081198765433'),
    new Contact(AccountId = accountsToInsert[12].Id, FirstName = 'Fitri', LastName = 'Handayani', Title = 'Talent & Organization Manager', Email = 'fitri.handayani@unilever.com', MobilePhone = '081234567892'),
    new Contact(AccountId = accountsToInsert[13].Id, FirstName = 'Arif', LastName = 'Hidayat', Title = 'Senior Culture & People Lead', Email = 'arif.hidayat@pti-cosmetics.com', MobilePhone = '081345678903'),
    new Contact(AccountId = accountsToInsert[14].Id, FirstName = 'Reza', LastName = 'Pahlevi', Title = 'Employee Welfare Specialist', Email = 'reza.pahlevi@garuda-indonesia.com', MobilePhone = '081567890125'),
    new Contact(AccountId = accountsToInsert[15].Id, FirstName = 'Rina', LastName = 'Kusuma', Title = 'HR Business Partner', Email = 'rina.kusuma@pertamina.com', MobilePhone = '081789012347')
};
insert contactsToInsert;
System.debug('Inserted ' + contactsToInsert.size() + ' Indonesian Contacts.');
