import XCTest
@testable import Detours

final class NetworkShareListTests: XCTestCase {
    // Recorded on Foundry with smbutil view -f against devtest.
    private let heading = "Password for devtest: \r\nShare                                           Type    Comments\r\n-------------------------------\r\n"

    func testSambaListing() throws {
        let listing = heading
            + "IPC$                                            Pipe    IPC Service (Samba 4.22.11-Debian-4.22.11+dfsg-0+deb13u3)\r\n"
            + "print$                                          Disk    Printer Drivers\r\n"
            + "Detours Qualification                           Disk    Detours whole-app stability qualification share\r\n"
            + "\r\n3 shares listed\r\n"
        XCTAssertEqual(try NetworkShareList.parse(listing, status: 0), ["Detours Qualification"])
    }

    func testDiskNamesUseByteColumnsAndKeepSpacesAndSlashes() throws {
        let rows = [
            row("Sales Zürich"), row("Data Disk"), row("Reports/2026"), row("月曜日"),
            row("This is a long name with spaces and ümlauts longer than 48 bytes"),
            row("Office", type: "Printer "), row("Admin$"), row("Control", type: "Pipe    ")
        ]
        let names = try NetworkShareList.parse(heading + rows.joined() + "\r\n8 shares listed\r\n", status: 0)
        XCTAssertEqual(Set(names), ["Sales Zürich", "Data Disk", "Reports/2026", "月曜日",
                                    "This is a long name with spaces and ümlauts longer than 48 bytes"])
    }

    func testOneOrNoShares() throws {
        XCTAssertEqual(try NetworkShareList.parse(heading + row("Team") + "\r\n1 shares listed\r\n", status: 0), ["Team"])
        XCTAssertEqual(try NetworkShareList.parse(heading + "\r\n0 shares listed\r\n", status: 0), [])
        XCTAssertEqual(try NetworkShareList.parse(heading + row("Hidden$") + "\r\n1 shares listed\r\n", status: 0), [])
    }

    func testErrorsAndIncompleteListing() {
        assertError("Password for devtest: \r\nsmbutil: server rejected the authentication: Authentication error\r\n", 77) {
            if case .authenticationFailed = $0 { return true }
            return false
        }
        for reason in ["No route to host", "Operation timed out"] {
            assertError("smbutil: server connection failed: \(reason)\r\n", 68) {
                if case .serverUnreachable = $0 { return true }
                return false
            }
        }
        for (text, status) in [(heading + "smbutil: unable to list resources: Broken pipe\r\n", Int32(74)),
                               (heading + row("Team") + "\r\n2 shares listed\r\n", 0),
                               (heading + "broken\r\n1 shares listed\r\n", 0), ("", 0)] {
            assertError(text, status) {
                if case .unknown = $0 { return true }
                return false
            }
        }
    }

    func testAddressUsesOnlyTypedUserHostAndPort() throws {
        let url = try XCTUnwrap(URL(string: "smb://other@[::1]:1445/Team"))
        XCTAssertEqual(try NetworkShareList.address(on: url, username: "Jürg @:/"), "//J%C3%BCrg%20%40%3A%2F@[::1]:1445")
        let server = try XCTUnwrap(URL(string: "smb://devtest"))
        XCTAssertEqual(try NetworkShareList.address(on: server, username: "DOMAIN;walker"), "//DOMAIN;walker@devtest")
        let invalid = try XCTUnwrap(URL(string: "smb://user:secret@devtest"))
        XCTAssertThrowsError(try NetworkShareList.address(on: invalid, username: "walker"))
    }

    private func row(_ name: String, type: String = "Disk    ") -> String {
        name + String(repeating: " ", count: max(0, 48 - name.utf8.count)) + type + "Disk    comment\r\n"
    }

    private func assertError(_ text: String, _ status: Int32, matches: (NetworkMountError) -> Bool) {
        XCTAssertThrowsError(try NetworkShareList.parse(text, status: status)) { error in
            guard let error = error as? NetworkMountError, matches(error) else {
                return XCTFail("Unexpected error: \(error)")
            }
        }
    }
}
