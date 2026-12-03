//
//  FirebaseRESTService.swift
//  ios-final-coursework
//
//  Bidirectional Firebase Auth & Cloud Firestore REST API client
//  with Keychain-backed Bearer token persistence and plist-only config.
//

import Foundation

public final class FirebaseRESTService: CloudSyncProtocol, @unchecked Sendable {
    public static let shared = FirebaseRESTService()

    private let apiKey: String
    private let projectID: String
    private let keychain: KeychainServiceProtocol

    private init(keychain: KeychainServiceProtocol = KeychainService.shared) {
        self.keychain = keychain
        var key = ""
        var project = ""
        if let path = Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist"),
           let plist = NSDictionary(contentsOfFile: path) {
            if let k = plist["API_KEY"] as? String { key = k }
            if let p = plist["PROJECT_ID"] as? String { project = p }
        }
        self.apiKey = key
        self.projectID = project
    }

    private var currentIDToken: String? {
        keychain.loadString(forKey: KeychainService.KeychainKey.firebaseIDToken)
    }

    private var isConfigured: Bool {
        !apiKey.isEmpty && !projectID.isEmpty
    }

    // MARK: - Firebase Auth REST

    @discardableResult
    public func signUp(email: String, password: String) async throws -> String {
        try await authRequest(endpoint: "accounts:signUp", email: email, password: password)
    }

    @discardableResult
    public func signIn(email: String, password: String) async throws -> String {
        try await authRequest(endpoint: "accounts:signInWithPassword", email: email, password: password)
    }

    public func sendPasswordReset(email: String) async throws {
        guard isConfigured,
              let url = URL(string: "https://identitytoolkit.googleapis.com/v1/accounts:sendOobCode?key=\(apiKey)") else {
            throw NSError(domain: "FirebaseAuthREST", code: 400, userInfo: [NSLocalizedDescriptionKey: "Firebase configuration is unavailable."])
        }

        let body: [String: Any] = [
            "requestType": "PASSWORD_RESET",
            "email": email
        ]

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)
        let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw Self.firebaseError(domain: "FirebaseAuthREST", data: json, fallback: "Unable to send password reset email.")
        }
    }

    private func authRequest(endpoint: String, email: String, password: String) async throws -> String {
        guard isConfigured,
              let url = URL(string: "https://identitytoolkit.googleapis.com/v1/\(endpoint)?key=\(apiKey)") else {
            throw URLError(.badURL)
        }

        let body: [String: Any] = [
            "email": email,
            "password": password,
            "returnSecureToken": true
        ]

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.data(for: request)
        let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any]

        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw Self.firebaseError(domain: "FirebaseAuthREST", data: json, fallback: "Authentication failed.")
        }

        if let token = json?["idToken"] as? String {
            try? keychain.saveString(token, forKey: KeychainService.KeychainKey.firebaseIDToken)
        }
        if let refresh = json?["refreshToken"] as? String {
            try? keychain.saveString(refresh, forKey: KeychainService.KeychainKey.firebaseRefreshToken)
        }
        return json?["localId"] as? String ?? ""
    }

    @discardableResult
    public func refreshTokenIfNeeded() async -> Bool {
        guard isConfigured,
              let refreshToken = keychain.loadString(forKey: KeychainService.KeychainKey.firebaseRefreshToken),
              let url = URL(string: "https://securetoken.googleapis.com/v1/token?key=\(apiKey)") else {
            return false
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        request.httpBody = "grant_type=refresh_token&refresh_token=\(refreshToken)".data(using: .utf8)

        guard let (data, response) = try? await URLSession.shared.data(for: request),
              let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let newIDToken = json["id_token"] as? String else {
            return false
        }

        try? keychain.saveString(newIDToken, forKey: KeychainService.KeychainKey.firebaseIDToken)
        if let newRefresh = json["refresh_token"] as? String {
            try? keychain.saveString(newRefresh, forKey: KeychainService.KeychainKey.firebaseRefreshToken)
        }
        return true
    }

    // MARK: - Firestore Write (PATCH)

    public func syncUserProfile(user: UserRecord) async throws {
        guard isConfigured else { return }
        let fields: [String: Any] = [
            "firstName": Self.string(user.firstName),
            "lastName": Self.string(user.lastName),
            "email": Self.string(user.email.lowercased()),
            "phone": Self.string(user.phone ?? ""),
            "province": Self.string(user.province ?? ""),
            "district": Self.string(user.district ?? ""),
            "town": Self.string(user.town ?? ""),
            "occupants": Self.integer(user.occupants),
            "updatedAt": Self.timestamp(Date())
        ]
        try await patchDocument(collection: "users", documentID: Self.sanitizedEmail(user.email), fields: fields)
    }

    public func syncBill(bill: BillRecord) async throws {
        guard isConfigured else { return }
        let fields: [String: Any] = [
            "userEmail": Self.string(bill.userEmail.lowercased()),
            "accountNumber": Self.string(bill.accountNumber),
            "customerName": Self.string(bill.customerName),
            "providerName": Self.string(bill.providerName),
            "billingMonth": Self.string(bill.billingMonth),
            "readingDate": Self.string(bill.readingDate),
            "dueDate": Self.string(bill.dueDate),
            "totalKWh": Self.double(bill.totalKWh),
            "monthlyBill": Self.double(bill.monthlyBill),
            "totalAmount": Self.double(bill.totalAmount),
            "currency": Self.string(bill.currency)
        ]
        try await patchDocument(collection: "bills", documentID: bill.id.uuidString, fields: fields)
    }

    public func syncAppliance(appliance: ApplianceRecord, userEmail: String) async throws {
        guard isConfigured else { return }
        let fields: [String: Any] = [
            "userEmail": Self.string(userEmail.lowercased()),
            "name": Self.string(appliance.name),
            "brand": Self.string(appliance.brand ?? ""),
            "category": Self.string(appliance.category ?? ""),
            "powerW": Self.integer(appliance.powerW),
            "quantity": Self.integer(appliance.quantity),
            "hoursPerDay": Self.double(appliance.hoursPerDay),
            "usageMode": Self.string(appliance.usageMode),
            "estimatedMonthlyKwh": Self.double(appliance.estimatedMonthlyKwh)
        ]
        try await patchDocument(collection: "appliances", documentID: appliance.id.uuidString, fields: fields)
    }

    // MARK: - Firestore Read (GET / Structured Query)

    public func fetchUserProfile(email: String) async throws -> UserRecord? {
        guard isConfigured else { return nil }
        let docID = Self.sanitizedEmail(email)
        guard let doc = try await getDocument(collection: "users", documentID: docID),
              let fields = doc["fields"] as? [String: Any] else {
            return nil
        }

        let first = Self.readString(fields["firstName"]) ?? ""
        let last = Self.readString(fields["lastName"]) ?? ""
        let resolvedEmail = (Self.readString(fields["email"]) ?? email).lowercased()
        let phone = Self.readString(fields["phone"])?.trimmedNilIfEmpty
        let province = Self.readString(fields["province"])?.trimmedNilIfEmpty
        let district = Self.readString(fields["district"])?.trimmedNilIfEmpty
        let town = Self.readString(fields["town"])?.trimmedNilIfEmpty
        let occupants = Self.readInt(fields["occupants"]) ?? 3

        guard !first.isEmpty || !last.isEmpty else { return nil }
        return UserRecord(
            firstName: first,
            lastName: last,
            email: resolvedEmail,
            phone: phone,
            province: province,
            district: district,
            town: town,
            occupants: occupants
        )
    }

    public func fetchBills(userEmail: String) async throws -> [BillRecord] {
        guard isConfigured else { return [] }
        let docs = try await runCollectionQuery(collection: "bills", userEmail: userEmail.lowercased())
        return docs.compactMap { doc in
            guard let namePath = doc["name"] as? String,
                  let fields = doc["fields"] as? [String: Any] else { return nil }
            let docIDString = namePath.components(separatedBy: "/").last ?? ""
            let id = UUID(uuidString: docIDString) ?? UUID()
            let totalKWh = Self.readDouble(fields["totalKWh"]) ?? 0
            let monthlyBill = Self.readDouble(fields["monthlyBill"]) ?? 0
            let totalAmount = Self.readDouble(fields["totalAmount"]) ?? monthlyBill
            let readingDate = Self.readString(fields["readingDate"]) ?? ""
            let billingMonth = Self.readString(fields["billingMonth"]) ?? ""
            let parsedDate = BillExtractionDraft.parseFlexibleDate(readingDate) ?? Date()

            return BillRecord(
                id: id,
                userEmail: userEmail.lowercased(),
                billingMonth: billingMonth,
                totalKWh: totalKWh,
                totalAmount: totalAmount,
                dueDate: Self.readString(fields["dueDate"]) ?? "",
                providerName: Self.readString(fields["providerName"]) ?? "CEB",
                scannedDate: parsedDate,
                periodStart: Calendar.current.date(byAdding: .day, value: -30, to: parsedDate) ?? parsedDate,
                periodEnd: parsedDate,
                accountNumber: Self.readString(fields["accountNumber"]) ?? "",
                customerName: Self.readString(fields["customerName"]) ?? "",
                readingDate: readingDate,
                monthlyBill: monthlyBill,
                currency: Self.readString(fields["currency"]) ?? "LKR",
                hasMonthlyBillValue: monthlyBill > 0
            )
        }
    }

    public func fetchAppliances(userEmail: String) async throws -> [ApplianceRecord] {
        guard isConfigured else { return [] }
        let docs = try await runCollectionQuery(collection: "appliances", userEmail: userEmail.lowercased())
        return docs.compactMap { doc in
            guard let namePath = doc["name"] as? String,
                  let fields = doc["fields"] as? [String: Any] else { return nil }
            let docIDString = namePath.components(separatedBy: "/").last ?? ""
            let id = UUID(uuidString: docIDString) ?? UUID()
            return ApplianceRecord(
                id: id,
                userEmail: userEmail.lowercased(),
                name: Self.readString(fields["name"]) ?? "Appliance",
                brand: Self.readString(fields["brand"])?.trimmedNilIfEmpty,
                category: Self.readString(fields["category"])?.trimmedNilIfEmpty,
                powerW: Self.readInt(fields["powerW"]) ?? 100,
                quantity: Self.readInt(fields["quantity"]) ?? 1,
                hoursPerDay: Self.readDouble(fields["hoursPerDay"]) ?? 1.0,
                usageMode: Self.readString(fields["usageMode"]) ?? "All day"
            )
        }
    }

    // MARK: - HTTP Helpers

    private func patchDocument(collection: String, documentID: String, fields: [String: Any]) async throws {
        let encodedID = documentID.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? documentID
        let endpoint = "https://firestore.googleapis.com/v1/projects/\(projectID)/databases/(default)/documents/\(collection)/\(encodedID)"
        guard let url = URL(string: endpoint) else { throw URLError(.badURL) }

        var request = URLRequest(url: url)
        request.httpMethod = "PATCH"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let token = currentIDToken {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        request.httpBody = try JSONSerialization.data(withJSONObject: ["fields": fields])

        let (data, response) = try await URLSession.shared.data(for: request)
        if let http = response as? HTTPURLResponse, http.statusCode == 401, await refreshTokenIfNeeded() {
            if let newToken = currentIDToken {
                request.setValue("Bearer \(newToken)", forHTTPHeaderField: "Authorization")
                let (retryData, retryResponse) = try await URLSession.shared.data(for: request)
                guard let retryHTTP = retryResponse as? HTTPURLResponse, (200...299).contains(retryHTTP.statusCode) else {
                    let json = try? JSONSerialization.jsonObject(with: retryData) as? [String: Any]
                    throw Self.firebaseError(domain: "FirestoreREST", data: json, fallback: "Firestore sync failed for \(collection)/\(documentID).")
                }
                return
            }
        }
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
            throw Self.firebaseError(domain: "FirestoreREST", data: json, fallback: "Firestore sync failed for \(collection)/\(documentID).")
        }
    }

    private func getDocument(collection: String, documentID: String) async throws -> [String: Any]? {
        let encodedID = documentID.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? documentID
        let endpoint = "https://firestore.googleapis.com/v1/projects/\(projectID)/databases/(default)/documents/\(collection)/\(encodedID)"
        guard let url = URL(string: endpoint) else { throw URLError(.badURL) }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        if let token = currentIDToken {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { return nil }
        if http.statusCode == 404 { return nil }
        guard (200...299).contains(http.statusCode) else {
            let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
            throw Self.firebaseError(domain: "FirestoreREST", data: json, fallback: "Firestore fetch failed.")
        }
        return try JSONSerialization.jsonObject(with: data) as? [String: Any]
    }

    private func runCollectionQuery(collection: String, userEmail: String) async throws -> [[String: Any]] {
        let endpoint = "https://firestore.googleapis.com/v1/projects/\(projectID)/databases/(default)/documents:runQuery"
        guard let url = URL(string: endpoint) else { throw URLError(.badURL) }

        let queryBody: [String: Any] = [
            "structuredQuery": [
                "from": [["collectionId": collection]],
                "where": [
                    "fieldFilter": [
                        "field": ["fieldPath": "userEmail"],
                        "op": "EQUAL",
                        "value": ["stringValue": userEmail]
                    ]
                ]
            ]
        ]

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let token = currentIDToken {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        request.httpBody = try JSONSerialization.data(withJSONObject: queryBody)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
            throw Self.firebaseError(domain: "FirestoreREST", data: json, fallback: "Firestore query failed for \(collection).")
        }

        guard let rows = try JSONSerialization.jsonObject(with: data) as? [[String: Any]] else {
            return []
        }
        return rows.compactMap { $0["document"] as? [String: Any] }
    }

    // MARK: - Firestore Value Encoders / Decoders

    private static func sanitizedEmail(_ email: String) -> String {
        let lowered = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        var result = ""
        for ch in lowered {
            if ch == "@" {
                result += "_at_"
            } else if ch.isASCII && (ch.isLetter || ch.isNumber || ch == "-" || ch == "_") {
                result.append(ch)
            } else {
                result.append("_")
            }
        }
        return result.isEmpty ? "unknown" : result
    }

    private static func string(_ value: String) -> [String: Any] { ["stringValue": value] }
    private static func double(_ value: Double) -> [String: Any] { ["doubleValue": value.isFinite ? value : 0.0] }
    private static func integer(_ value: Int) -> [String: Any] { ["integerValue": String(value)] }
    private static func timestamp(_ date: Date) -> [String: Any] {
        ["timestampValue": ISO8601DateFormatter().string(from: date)]
    }

    private static func readString(_ raw: Any?) -> String? {
        (raw as? [String: Any])?["stringValue"] as? String
    }

    private static func readInt(_ raw: Any?) -> Int? {
        guard let str = (raw as? [String: Any])?["integerValue"] as? String else { return nil }
        return Int(str)
    }

    private static func readDouble(_ raw: Any?) -> Double? {
        let dict = raw as? [String: Any]
        if let d = dict?["doubleValue"] as? Double { return d }
        if let i = dict?["integerValue"] as? String { return Double(i) }
        return nil
    }

    private static func firebaseError(domain: String, data: [String: Any]?, fallback: String) -> NSError {
        let message = (data?["error"] as? [String: Any])?["message"] as? String ?? fallback
        return NSError(domain: domain, code: 400, userInfo: [NSLocalizedDescriptionKey: message])
    }
}

private extension URLSession {
    static func data(for request: URLRequest) async throws -> (Data, URLResponse) {
        try await URLSession.shared.data(for: request)
    }
}
