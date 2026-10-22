// Step 1: Fetch Users
User salesUser = [SELECT Id FROM User WHERE Username = 'testsales@tsi.com' LIMIT 1];
User teamLead = [SELECT Id FROM User WHERE Username LIKE 'teamlead%' LIMIT 1];

// Step 2: Fetch Accounts & Contacts
Map<String, Account> accMap = new Map<String, Account>();
for (Account a : [SELECT Id, Name, BillingStreet, BillingCity, BillingLatitude, BillingLongitude, (SELECT Id, FirstName, LastName, Name FROM Contacts) FROM Account]) {
    accMap.put(a.Name, a);
}

DateTime now = DateTime.now();

List<Visit_Form__c> yellowRedVisits = new List<Visit_Form__c>();

// ==========================================
// YELLOW 1: PT Bank Central Asia Tbk (BCA) - Sales User
// Tier: Coaching Needed (Score: 65)
// Park: Beach Safari Batang
// Reason for coaching: Duration was short (17 mins), notes lack clear next step date
// ==========================================
Account accBca = accMap.get('PT Bank Central Asia Tbk (BCA)');
Contact conBca = accBca.Contacts[0];
yellowRedVisits.add(new Visit_Form__c(
    OwnerId = salesUser.Id,
    Account__c = accBca.Id,
    Contact__c = conBca.Id,
    Target_Type__c = 'Account_Contact',
    Status__c = 'Completed',
    Preferred_Park_Location__c = 'Beach Safari Batang',
    Visit_Purpose__c = 'Initial Canvassing / Discovery',
    Event_Type__c = 'Team Building',
    Interested_Packages__c = 'Tickets;Venue',
    Budget_Status__c = 'In Planning / Pending',
    Decision_Role__c = 'Influencer / Committee',
    Final_Approver_Identified__c = false,
    Booking_Urgency__c = 'Next Quarter',
    Estimated_Pax__c = 150,
    Estimated_Budget_Per_Pax__c = 'IDR 500k - 1M',
    Total_Estimated_Budget__c = 112500000,
    Meeting_Summary__c = 'Pertemuan singkat dengan divisi HR BCA terkait rencana outbound employee di Beach Safari Batang. Klien tertarik konsep konservasi lumba-lumba. Namun belum ada tanggal pasti dan PIC pengambil keputusan belum hadir.',
    Check_In_Time__c = now.addDays(-4).addHours(-3),
    Check_Out_Time__c = now.addDays(-4).addHours(-3).addMinutes(17),
    Visit_Duration_Minutes__c = 17,
    Check_In_Location__Latitude__s = accBca.BillingLatitude + 0.0003,
    Check_In_Location__Longitude__s = accBca.BillingLongitude + 0.0002,
    Check_In_Distance_Meters__c = 38.5,
    Check_In_Accuracy_Meters__c = 9.0,
    Check_In_Address__c = accBca.BillingStreet + ', ' + accBca.BillingCity,
    Check_Out_Location__Latitude__s = accBca.BillingLatitude + 0.0003,
    Check_Out_Location__Longitude__s = accBca.BillingLongitude + 0.0002,
    Check_Out_Distance_Meters__c = 39.0,
    Check_Out_Accuracy_Meters__c = 9.5,
    Check_Out_From_Check_In_Meters__c = 1.2,
    Check_Out_Address__c = accBca.BillingStreet + ', ' + accBca.BillingCity,
    Is_Outside_Geofence__c = false,
    Is_Short_Visit__c = false,
    Photo_Captured_At__c = now.addDays(-4).addHours(-3).addMinutes(8),
    Photo_Location__Latitude__s = accBca.BillingLatitude + 0.0003,
    Photo_Location__Longitude__s = accBca.BillingLongitude + 0.0002,
    Is_Duplicate_Photo__c = false,
    Signed_By_Name__c = conBca.Name,
    Signature_Captured_At__c = now.addDays(-4).addHours(-3).addMinutes(16),
    Signature_Location__Latitude__s = accBca.BillingLatitude + 0.0003,
    Signature_Location__Longitude__s = accBca.BillingLongitude + 0.0002,
    Signature_Distance_From_Check_In_Meters__c = 0.8,
    Location_Score__c = 20,
    Duration_Score__c = 10,
    Proof_Score__c = 5,
    Telemetry_Score__c = 35,
    AI_Scoring_Status__c = 'Scored',
    AI_Consistency_Score__c = 12,
    AI_Summary_Score__c = 18,
    Visit_Verification_Tier__c = 'Coaching Needed',
    Investigation_Status__c = 'Not Required',
    AI_Audit_Summary__c = 'Kunjungan valid secara lokasi (38m) tetapi durasi cukup singkat (17 menit). PIC belum memiliki otoritas budget final. Perlu coaching untuk teknik penetrasi komite pengambil keputusan di sektor perbankan.'
));

// ==========================================
// YELLOW 2: PT Indofood Sukses Makmur Tbk - Team Lead Demo
// Tier: Coaching Needed (Score: 68)
// Park: Solo Safari
// Reason for coaching: BANT partially qualified, catering package details missing
// ==========================================
Account accIndofood = accMap.get('PT Indofood Sukses Makmur Tbk');
Contact conIndofood = accIndofood.Contacts[0];
yellowRedVisits.add(new Visit_Form__c(
    OwnerId = teamLead.Id,
    Account__c = accIndofood.Id,
    Contact__c = conIndofood.Id,
    Target_Type__c = 'Account_Contact',
    Status__c = 'Completed',
    Preferred_Park_Location__c = 'Solo Safari',
    Visit_Purpose__c = 'Follow-Up / Proposal Review',
    Event_Type__c = 'Family Gathering',
    Interested_Packages__c = 'Tickets;Catering',
    Budget_Status__c = 'In Planning / Pending',
    Decision_Role__c = 'Influencer / Committee',
    Final_Approver_Identified__c = true,
    Booking_Urgency__c = 'Next Quarter',
    Estimated_Pax__c = 200,
    Estimated_Budget_Per_Pax__c = '< IDR 500k',
    Total_Estimated_Budget__c = 90000000,
    Meeting_Summary__c = 'Diskusi proposal gathering karyawan divisi logistik Indofood di Solo Safari. Klien menyukai paket satwa edukatif, namun meminta penyesuaian menu catering lokal Solo. Anggaran masih dalam pengajuan internal.',
    Check_In_Time__c = now.addDays(-3).addHours(-4),
    Check_Out_Time__c = now.addDays(-3).addHours(-4).addMinutes(22),
    Visit_Duration_Minutes__c = 22,
    Check_In_Location__Latitude__s = accIndofood.BillingLatitude + 0.0004,
    Check_In_Location__Longitude__s = accIndofood.BillingLongitude - 0.0002,
    Check_In_Distance_Meters__c = 48.0,
    Check_In_Accuracy_Meters__c = 11.0,
    Check_In_Address__c = accIndofood.BillingStreet + ', ' + accIndofood.BillingCity,
    Check_Out_Location__Latitude__s = accIndofood.BillingLatitude + 0.0004,
    Check_Out_Location__Longitude__s = accIndofood.BillingLongitude - 0.0002,
    Check_Out_Distance_Meters__c = 47.5,
    Check_Out_Accuracy_Meters__c = 10.5,
    Check_Out_From_Check_In_Meters__c = 1.0,
    Check_Out_Address__c = accIndofood.BillingStreet + ', ' + accIndofood.BillingCity,
    Is_Outside_Geofence__c = false,
    Is_Short_Visit__c = false,
    Photo_Captured_At__c = now.addDays(-3).addHours(-4).addMinutes(10),
    Photo_Location__Latitude__s = accIndofood.BillingLatitude + 0.0004,
    Photo_Location__Longitude__s = accIndofood.BillingLongitude - 0.0002,
    Is_Duplicate_Photo__c = false,
    Signed_By_Name__c = conIndofood.Name,
    Signature_Captured_At__c = now.addDays(-3).addHours(-4).addMinutes(20),
    Signature_Location__Latitude__s = accIndofood.BillingLatitude + 0.0004,
    Signature_Location__Longitude__s = accIndofood.BillingLongitude - 0.0002,
    Signature_Distance_From_Check_In_Meters__c = 0.5,
    Location_Score__c = 20,
    Duration_Score__c = 12,
    Proof_Score__c = 5,
    Telemetry_Score__c = 37,
    AI_Scoring_Status__c = 'Scored',
    AI_Consistency_Score__c = 13,
    AI_Summary_Score__c = 18,
    Visit_Verification_Tier__c = 'Coaching Needed',
    Investigation_Status__c = 'Not Required',
    AI_Audit_Summary__c = 'Telemetri terverifikasi. Catatan pertemuan sudah mencakup kebutuhan dasar namun belum mendetailkan breakdown menu katering dan alternatif tanggal kunjungan. Perlu follow up revisi harga dalam 3 hari.'
));

// ==========================================
// YELLOW 3: PT Kalbe Farma Tbk - Sales User
// Tier: Coaching Needed (Score: 61)
// Park: Multiple / Undecided
// Reason for coaching: Low summary depth, lack of next step commitments
// ==========================================
Account accKalbe = accMap.get('PT Kalbe Farma Tbk');
Contact conKalbe = accKalbe.Contacts[0];
yellowRedVisits.add(new Visit_Form__c(
    OwnerId = salesUser.Id,
    Account__c = accKalbe.Id,
    Contact__c = conKalbe.Id,
    Target_Type__c = 'Account_Contact',
    Status__c = 'Completed',
    Preferred_Park_Location__c = 'Multiple / Undecided',
    Visit_Purpose__c = 'Initial Canvassing / Discovery',
    Event_Type__c = 'Corporate Meeting',
    Interested_Packages__c = 'Hotel;Venue',
    Budget_Status__c = 'In Planning / Pending',
    Decision_Role__c = 'Gatekeeper',
    Final_Approver_Identified__c = false,
    Booking_Urgency__c = 'Next Year',
    Estimated_Pax__c = 100,
    Estimated_Budget_Per_Pax__c = '> IDR 1M',
    Total_Estimated_Budget__c = 120000000,
    Meeting_Summary__c = 'Kunjungan perkenalan ke Kalbe Farma. Bertemu dengan bagian GA dan sekretariat direksi. Mempresentasikan company profile TSI dan pilihan resort di Bogor & Bali. Klien minta dikirimkan brosur via email.',
    Check_In_Time__c = now.addDays(-2).addHours(-2),
    Check_Out_Time__c = now.addDays(-2).addHours(-2).addMinutes(19),
    Visit_Duration_Minutes__c = 19,
    Check_In_Location__Latitude__s = accKalbe.BillingLatitude + 0.0005,
    Check_In_Location__Longitude__s = accKalbe.BillingLongitude + 0.0003,
    Check_In_Distance_Meters__c = 62.0,
    Check_In_Accuracy_Meters__c = 12.0,
    Check_In_Address__c = accKalbe.BillingStreet + ', ' + accKalbe.BillingCity,
    Check_Out_Location__Latitude__s = accKalbe.BillingLatitude + 0.0005,
    Check_Out_Location__Longitude__s = accKalbe.BillingLongitude + 0.0003,
    Check_Out_Distance_Meters__c = 63.0,
    Check_Out_Accuracy_Meters__c = 12.5,
    Check_Out_From_Check_In_Meters__c = 1.5,
    Check_Out_Address__c = accKalbe.BillingStreet + ', ' + accKalbe.BillingCity,
    Is_Outside_Geofence__c = false,
    Is_Short_Visit__c = false,
    Photo_Captured_At__c = now.addDays(-2).addHours(-2).addMinutes(7),
    Photo_Location__Latitude__s = accKalbe.BillingLatitude + 0.0005,
    Photo_Location__Longitude__s = accKalbe.BillingLongitude + 0.0003,
    Is_Duplicate_Photo__c = false,
    Signed_By_Name__c = conKalbe.Name,
    Signature_Captured_At__c = now.addDays(-2).addHours(-2).addMinutes(18),
    Signature_Location__Latitude__s = accKalbe.BillingLatitude + 0.0005,
    Signature_Location__Longitude__s = accKalbe.BillingLongitude + 0.0003,
    Signature_Distance_From_Check_In_Meters__c = 1.0,
    Location_Score__c = 18,
    Duration_Score__c = 10,
    Proof_Score__c = 5,
    Telemetry_Score__c = 33,
    AI_Scoring_Status__c = 'Scored',
    AI_Consistency_Score__c = 11,
    AI_Summary_Score__c = 17,
    Visit_Verification_Tier__c = 'Coaching Needed',
    Investigation_Status__c = 'Not Required',
    AI_Audit_Summary__c = 'Pertemuan hanya mencapai level Gatekeeper tanpa identifikasi kebutuhan spesifik atau komitmen tindak lanjut. Rep perlu pendampingan coaching untuk strategi bypassing gatekeeper ke level VP HR.'
));

// ==========================================
// YELLOW 4: PT Paragon Technology and Innovation - Team Lead Demo
// Tier: Coaching Needed (Score: 71)
// Park: Taman Safari Bali
// Reason for coaching: Good meeting but missing confirmation on final budget approval
// ==========================================
Account accParagon = accMap.get('PT Paragon Technology and Innovation');
Contact conParagon = accParagon.Contacts[0];
yellowRedVisits.add(new Visit_Form__c(
    OwnerId = teamLead.Id,
    Account__c = accParagon.Id,
    Contact__c = conParagon.Id,
    Target_Type__c = 'Account_Contact',
    Status__c = 'Completed',
    Preferred_Park_Location__c = 'Taman Safari Bali',
    Visit_Purpose__c = 'Follow-Up / Proposal Review',
    Event_Type__c = 'Team Building',
    Interested_Packages__c = 'Tickets;Hotel;Catering;Venue',
    Budget_Status__c = 'In Planning / Pending',
    Decision_Role__c = 'Influencer / Committee',
    Final_Approver_Identified__c = true,
    Booking_Urgency__c = 'Next Quarter',
    Estimated_Pax__c = 180,
    Estimated_Budget_Per_Pax__c = '> IDR 1M',
    Total_Estimated_Budget__c = 220000000,
    Meeting_Summary__c = 'Review penawaran paket leadership retreat brand Wardah di Bali Safari & Marine Park. Klien sangat tertarik dengan safari journey malam dan akomodasi Mara River Safari Lodge. Menunggu persetujuan budget dari direksi.',
    Check_In_Time__c = now.addDays(-1).addHours(-6),
    Check_Out_Time__c = now.addDays(-1).addHours(-6).addMinutes(28),
    Visit_Duration_Minutes__c = 28,
    Check_In_Location__Latitude__s = accParagon.BillingLatitude + 0.0002,
    Check_In_Location__Longitude__s = accParagon.BillingLongitude - 0.0001,
    Check_In_Distance_Meters__c = 24.0,
    Check_In_Accuracy_Meters__c = 8.0,
    Check_In_Address__c = accParagon.BillingStreet + ', ' + accParagon.BillingCity,
    Check_Out_Location__Latitude__s = accParagon.BillingLatitude + 0.0002,
    Check_Out_Location__Longitude__s = accParagon.BillingLongitude - 0.0001,
    Check_Out_Distance_Meters__c = 25.0,
    Check_Out_Accuracy_Meters__c = 8.5,
    Check_Out_From_Check_In_Meters__c = 1.1,
    Check_Out_Address__c = accParagon.BillingStreet + ', ' + accParagon.BillingCity,
    Is_Outside_Geofence__c = false,
    Is_Short_Visit__c = false,
    Photo_Captured_At__c = now.addDays(-1).addHours(-6).addMinutes(12),
    Photo_Location__Latitude__s = accParagon.BillingLatitude + 0.0002,
    Photo_Location__Longitude__s = accParagon.BillingLongitude - 0.0001,
    Is_Duplicate_Photo__c = false,
    Signed_By_Name__c = conParagon.Name,
    Signature_Captured_At__c = now.addDays(-1).addHours(-6).addMinutes(26),
    Signature_Location__Latitude__s = accParagon.BillingLatitude + 0.0002,
    Signature_Location__Longitude__s = accParagon.BillingLongitude - 0.0001,
    Signature_Distance_From_Check_In_Meters__c = 0.9,
    Location_Score__c = 20,
    Duration_Score__c = 13,
    Proof_Score__c = 5,
    Telemetry_Score__c = 38,
    AI_Scoring_Status__c = 'Scored',
    AI_Consistency_Score__c = 14,
    AI_Summary_Score__c = 19,
    Visit_Verification_Tier__c = 'Coaching Needed',
    Investigation_Status__c = 'Not Required',
    AI_Audit_Summary__c = 'Kunjungan berjalan sangat baik secara telemetri dan interaksi. Poin coaching: rep perlu meminta jadwal presentasi langsung ke direksi pemegang anggaran untuk mempercepat closing.'
));

// ==========================================
// YELLOW 5: PT Garuda Indonesia (Persero) Tbk - Team Lead Demo
// Tier: Coaching Needed (Score: 66)
// Park: Solo Safari
// Reason for coaching: Low proof score, signature distance slightly offset
// ==========================================
Account accGaruda = accMap.get('PT Garuda Indonesia (Persero) Tbk');
Contact conGaruda = accGaruda.Contacts[0];
yellowRedVisits.add(new Visit_Form__c(
    OwnerId = teamLead.Id,
    Account__c = accGaruda.Id,
    Contact__c = conGaruda.Id,
    Target_Type__c = 'Account_Contact',
    Status__c = 'Completed',
    Preferred_Park_Location__c = 'Solo Safari',
    Visit_Purpose__c = 'Initial Canvassing / Discovery',
    Event_Type__c = 'Corporate Meeting',
    Interested_Packages__c = 'Tickets;Catering',
    Budget_Status__c = 'In Planning / Pending',
    Decision_Role__c = 'Influencer / Committee',
    Final_Approver_Identified__c = false,
    Booking_Urgency__c = 'Next Quarter',
    Estimated_Pax__c = 250,
    Estimated_Budget_Per_Pax__c = 'IDR 500k - 1M',
    Total_Estimated_Budget__c = 150000000,
    Meeting_Summary__c = 'Diskusi dengan serikat karyawan Garuda Indonesia terkait rencana family day di Solo Safari. Tertarik fasilitas Makunde Bistro dan pertunjukan edukasi satwa. PIC meminta paket khusus BUMN.',
    Check_In_Time__c = now.addDays(-1).addHours(-2),
    Check_Out_Time__c = now.addDays(-1).addHours(-2).addMinutes(21),
    Visit_Duration_Minutes__c = 21,
    Check_In_Location__Latitude__s = accGaruda.BillingLatitude + 0.0003,
    Check_In_Location__Longitude__s = accGaruda.BillingLongitude + 0.0003,
    Check_In_Distance_Meters__c = 42.0,
    Check_In_Accuracy_Meters__c = 10.0,
    Check_In_Address__c = accGaruda.BillingStreet + ', ' + accGaruda.BillingCity,
    Check_Out_Location__Latitude__s = accGaruda.BillingLatitude + 0.0003,
    Check_Out_Location__Longitude__s = accGaruda.BillingLongitude + 0.0003,
    Check_Out_Distance_Meters__c = 43.0,
    Check_Out_Accuracy_Meters__c = 10.5,
    Check_Out_From_Check_In_Meters__c = 1.8,
    Check_Out_Address__c = accGaruda.BillingStreet + ', ' + accGaruda.BillingCity,
    Is_Outside_Geofence__c = false,
    Is_Short_Visit__c = false,
    Photo_Captured_At__c = now.addDays(-1).addHours(-2).addMinutes(9),
    Photo_Location__Latitude__s = accGaruda.BillingLatitude + 0.0003,
    Photo_Location__Longitude__s = accGaruda.BillingLongitude + 0.0003,
    Is_Duplicate_Photo__c = false,
    Signed_By_Name__c = conGaruda.Name,
    Signature_Captured_At__c = now.addDays(-1).addHours(-2).addMinutes(19),
    Signature_Location__Latitude__s = accGaruda.BillingLatitude + 0.0003,
    Signature_Location__Longitude__s = accGaruda.BillingLongitude + 0.0003,
    Signature_Distance_From_Check_In_Meters__c = 1.5,
    Location_Score__c = 20,
    Duration_Score__c = 11,
    Proof_Score__c = 5,
    Telemetry_Score__c = 36,
    AI_Scoring_Status__c = 'Scored',
    AI_Consistency_Score__c = 12,
    AI_Summary_Score__c = 18,
    Visit_Verification_Tier__c = 'Coaching Needed',
    Investigation_Status__c = 'Not Required',
    AI_Audit_Summary__c = 'Telemetri valid. Kualifikasi BUMN memerlukan proses pengadaan berjenjang. Rekomendasi coaching: siapkan proposal resmi skema kemitraan korporasi BUMN dengan diskon progresif.'
));

// ==========================================
// RED 1: PT Pertamina Patra Niaga - Team Lead Demo
// Tier: Flagged for Investigation (Score: 31)
// Park: Beach Safari Batang
// Reason for flag: Off-site check-in (452m away) + short duration (8 mins)
// ==========================================
Account accPertamina = accMap.get('PT Pertamina Patra Niaga');
Contact conPertamina = accPertamina.Contacts[0];
yellowRedVisits.add(new Visit_Form__c(
    OwnerId = teamLead.Id,
    Account__c = accPertamina.Id,
    Contact__c = conPertamina.Id,
    Target_Type__c = 'Account_Contact',
    Status__c = 'Completed',
    Preferred_Park_Location__c = 'Beach Safari Batang',
    Visit_Purpose__c = 'Initial Canvassing / Discovery',
    Event_Type__c = 'Corporate Meeting',
    Interested_Packages__c = 'Tickets;Catering',
    Budget_Status__c = 'No Budget Yet',
    Decision_Role__c = 'Gatekeeper',
    Final_Approver_Identified__c = false,
    Booking_Urgency__c = 'Next Year',
    Estimated_Pax__c = 50,
    Estimated_Budget_Per_Pax__c = '< IDR 500k',
    Total_Estimated_Budget__c = 20000000,
    Meeting_Summary__c = 'Mampir sebentar ke kantor Pertamina. Hanya titip kartu nama dan brosur ke resepsionis karena PIC sedang rapat di luar.',
    Check_In_Time__c = now.addDays(-2).addHours(-5),
    Check_Out_Time__c = now.addDays(-2).addHours(-5).addMinutes(8),
    Visit_Duration_Minutes__c = 8,
    Check_In_Location__Latitude__s = accPertamina.BillingLatitude + 0.0041,
    Check_In_Location__Longitude__s = accPertamina.BillingLongitude + 0.0035,
    Check_In_Distance_Meters__c = 452.0,
    Check_In_Accuracy_Meters__c = 15.0,
    Check_In_Address__c = 'Jl. H.R. Rasuna Said (Luar Area Wisma Tugu), Jakarta Selatan',
    Check_Out_Location__Latitude__s = accPertamina.BillingLatitude + 0.0041,
    Check_Out_Location__Longitude__s = accPertamina.BillingLongitude + 0.0035,
    Check_Out_Distance_Meters__c = 455.0,
    Check_Out_Accuracy_Meters__c = 16.0,
    Check_Out_From_Check_In_Meters__c = 4.0,
    Check_Out_Address__c = 'Jl. H.R. Rasuna Said (Luar Area Wisma Tugu), Jakarta Selatan',
    Is_Outside_Geofence__c = true,
    Is_Short_Visit__c = true,
    Fraud_Flag_Reasons__c = 'Off-site check-in with short visit',
    Photo_Captured_At__c = now.addDays(-2).addHours(-5).addMinutes(3),
    Photo_Location__Latitude__s = accPertamina.BillingLatitude + 0.0041,
    Photo_Location__Longitude__s = accPertamina.BillingLongitude + 0.0035,
    Is_Duplicate_Photo__c = false,
    Signed_By_Name__c = 'Resepsionis Kantor',
    Signature_Captured_At__c = now.addDays(-2).addHours(-5).addMinutes(7),
    Signature_Location__Latitude__s = accPertamina.BillingLatitude + 0.0041,
    Signature_Location__Longitude__s = accPertamina.BillingLongitude + 0.0035,
    Signature_Distance_From_Check_In_Meters__c = 2.0,
    Location_Score__c = 0,
    Duration_Score__c = 0,
    Proof_Score__c = 11,
    Telemetry_Score__c = 11,
    AI_Scoring_Status__c = 'Scored',
    AI_Consistency_Score__c = 8,
    AI_Summary_Score__c = 12,
    Visit_Verification_Tier__c = 'Flagged for Investigation',
    Investigation_Status__c = 'Pending Manager Review',
    Manager_Alerted_At__c = now.addDays(-2).addHours(-4),
    AI_Audit_Summary__c = 'PERINGATAN FRAUD: Check-in terdeteksi 452 meter di luar geofence gedung Wisma Tugu II dan durasi kunjungan hanya 8 menit. Tanda tangan bukan dari PIC terdaftar melainkan resepsionis. Memerlukan investigasi manajer.'
));

insert yellowRedVisits;
System.debug('SUCCESS: Inserted ' + yellowRedVisits.size() + ' yellow and red visits.');
