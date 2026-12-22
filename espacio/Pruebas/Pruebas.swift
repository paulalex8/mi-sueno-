import XCTest

/// Recorre la app como lo harías tú: permiso, búsqueda, revisar y borrar
final class Pruebas: XCTestCase {
    let sb = XCUIApplication(bundleIdentifier: "com.apple.springboard")

    func foto(_ n: String) { try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "/tmp/espacio/\(n).png")) }

    /// Toca el botón del aviso del sistema que contenga alguno de esos textos
    @discardableResult func aviso(_ t: [String], _ app: XCUIApplication, espera: TimeInterval = 25) -> Bool {
        let fin = Date(timeIntervalSinceNow: espera)
        while Date() < fin {
            for q in [sb, app] {
                for x in t {
                    let b = q.alerts.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", x)).firstMatch
                    if b.exists { b.tap(); return true }
                    let s = q.sheets.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", x)).firstMatch
                    if s.exists { s.tap(); return true }
                }
            }
            usleep(400_000)
        }
        return false
    }

    func testRecorrido() throws {
        let app = XCUIApplication()
        app.launchEnvironment["ESPACIO_VOLCAR"] = "/tmp/espacio/ahora.json"
        app.launch()
        let e = app.buttons["empezar"]
        if e.waitForExistence(timeout: 15) {
            foto("0-permiso")
            e.tap()
            XCTAssertTrue(aviso(["Full Access", "acceso total"], app), "aviso de fotos")
        }
        XCTAssertTrue(app.descendants(matching: .any)["listo"].waitForExistence(timeout: 180), "terminó de buscar")
        sleep(3)
        foto("1-inicio")
        try? FileManager.default.copyItem(atPath: "/tmp/espacio/ahora.json", toPath: "/tmp/espacio/antes.json")
        app.swipeUp(); sleep(1); foto("1b-inicio-abajo"); app.swipeDown(); sleep(1)

        for c in ["repetidas", "parecidas", "capturas", "videos", "grabaciones", "borrosas"] {
            let t = app.buttons["t-" + c]
            if !t.exists { continue }
            for _ in 0..<3 where !t.isHittable { app.swipeUp(); sleep(1) }
            t.tap(); sleep(2)
            if c == "capturas", app.buttons["f-Todas"].exists { app.buttons["f-Todas"].tap(); sleep(1) }
            foto("2-" + c)
            if c == "parecidas", app.buttons["Ver grande"].firstMatch.exists {
                app.buttons["Ver grande"].firstMatch.tap(); sleep(2); foto("3-visor"); app.buttons["Cerrar"].tap(); sleep(1)
            }
            app.navigationBars.buttons.firstMatch.tap(); sleep(1)
            app.swipeDown(); sleep(1)
        }

        let b = app.buttons["borrar"].firstMatch
        XCTAssertTrue(b.waitForExistence(timeout: 5), "botón de borrar")
        b.tap(); sleep(2); foto("4-confirmar")
        XCTAssertTrue(aviso(["Delete", "Eliminar"], app), "confirmación del sistema")
        XCTAssertTrue(app.staticTexts["liberado"].waitForExistence(timeout: 20), "aviso de liberado")
        sleep(1); foto("5-listo")
        app.swipeDown(velocity: .fast); sleep(1)
        app.terminate(); app.launch()
        XCTAssertTrue(app.descendants(matching: .any)["listo"].waitForExistence(timeout: 60), "segunda búsqueda")
        sleep(3); foto("6-despues")
    }
}
