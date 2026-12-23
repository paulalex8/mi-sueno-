import XCTest

/// Recorre la app como lo harías tú: permiso, búsqueda, revisar, borrar y actualizarse sola
final class Pruebas: XCTestCase {
    let sb = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    override func setUp() { continueAfterFailure = false }

    func foto(_ n: String) { try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "/tmp/espacio/\(n).png")) }
    func hay(_ app: XCUIApplication, _ t: String) -> XCUIElement { app.webViews.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", t)).firstMatch }

    /// Espera un texto de la página; si no llega deja la foto y lo que sí había
    func espera(_ app: XCUIApplication, _ t: String, _ seg: TimeInterval, _ que: String) {
        if hay(app, t).waitForExistence(timeout: seg) { return }
        foto("fallo-" + t.replacingOccurrences(of: " ", with: "-"))
        try? app.debugDescription.write(toFile: "/tmp/espacio/arbol.txt", atomically: true, encoding: .utf8)
        XCTFail(que)
    }

    /// Que quede en medio de la pantalla: ni debajo de la barra fija ni del botón de borrar
    func acerca(_ t: XCUIElement, _ app: XCUIApplication) {
        guard t.waitForExistence(timeout: 40) else { return }      // las Macs de prueba a veces van muy lentas
        for _ in 0..<12 {
            let y = t.frame.midY / app.frame.height
            if y > 0.76 { app.swipeUp(velocity: .slow) } else if y < 0.26 { app.swipeDown(velocity: .slow) } else { return }
            sleep(1)
        }
    }

    @discardableResult func aviso(_ t: [String], _ app: XCUIApplication, espera: TimeInterval = 25) -> Bool {
        let fin = Date(timeIntervalSinceNow: espera)
        while Date() < fin {
            for q in [sb, app] {
                for x in t {
                    for c in [q.alerts.buttons, q.sheets.buttons] {
                        let b = c.matching(NSPredicate(format: "label CONTAINS[c] %@", x)).firstMatch
                        if b.exists { b.tap(); return true }
                    }
                }
            }
            usleep(400_000)
        }
        return false
    }

    func test1Recorrido() throws {
        let app = XCUIApplication()
        app.launchEnvironment["ESPACIO_VOLCAR"] = "/tmp/espacio/antes.json"
        app.launchEnvironment["ESPACIO_WEB"] = "http://127.0.0.1:8899/nada/"      // que no se cambie de versión a media prueba
        app.launchEnvironment["ESPACIO_PC"] = "{\"v\":1,\"t\":\(Int(Date().timeIntervalSince1970)),\"sistema\":9e9,\"dcim\":0,\"apps\":[[\"Prueba Uno\",9e9,2e9],[\"Prueba Dos\",3e9,1e9]]}"
        app.launch()
        let e = hay(app, "Empezar"), ya = hay(app, "Listo"), fin = Date(timeIntervalSinceNow: 180)
        while !e.exists, !ya.exists, Date() < fin { sleep(2) }
        if !ya.exists {      // en un segundo intento el permiso ya está dado
            XCTAssertTrue(e.exists, "pantalla de permiso")
            sleep(1); foto("0-permiso")
            e.tap()
            XCTAssertTrue(aviso(["Full Access", "acceso total"], app), "aviso de fotos")
        }
        XCTAssertTrue(hay(app, "Listo").waitForExistence(timeout: 300), "terminó de buscar")
        sleep(4); foto("1-inicio")
        XCTAssertTrue(hay(app, "Prueba Uno").exists, "dice qué apps, medidas por la PC")
        acerca(hay(app, "Prueba Uno"), app); hay(app, "Prueba Uno").tap(); sleep(1); foto("1c-apps"); hay(app, "Prueba Uno").tap(); sleep(1)
        app.swipeUp(); sleep(2); foto("1b-inicio-abajo"); app.swipeDown(); sleep(1)

        for c in ["Repetidas", "Parecidas", "Capturas", "Tus videos", "Borrosas"] {
            let t = app.webViews.buttons[c].firstMatch
            if !t.exists { continue }
            acerca(t, app); t.tap(); sleep(1)
            let v = app.webViews.buttons["Ver " + c].firstMatch
            if v.exists { acerca(v, app); if c == "Capturas" { foto("1d-elegido") }; v.tap(); sleep(3) }
            if !app.webViews.buttons["Atrás"].firstMatch.waitForExistence(timeout: 30) { foto("fallo-" + c.prefix(6)); try? app.debugDescription.write(toFile: "/tmp/espacio/arbol.txt", atomically: true, encoding: .utf8); XCTFail("no abrió \(c)"); return }
            if c == "Capturas" { hay(app, "Todas").tap(); sleep(1) }
            foto("2-" + c.prefix(6))
            if c == "Parecidas" {
                hay(app, "Ver grande").tap(); sleep(3); foto("3-visor"); app.webViews.buttons["Cerrar"].firstMatch.tap(); sleep(1)
            }
            if c == "Tus videos" { hay(app, "Ver grande").tap(); sleep(4); foto("3-video"); app.terminate(); app.launchEnvironment["ESPACIO_VOLCAR"] = "/tmp/espacio/otra.json"; app.launch(); XCTAssertTrue(hay(app, "Listo").waitForExistence(timeout: 240), "vuelve a abrir"); sleep(2); continue }
            sleep(1); app.webViews.buttons["Atrás"].firstMatch.tap(); sleep(1)
            acerca(t, app); t.tap(); sleep(1)      // quitarla de lo elegido
            app.swipeDown(); sleep(1)
        }

        app.launchEnvironment["ESPACIO_VOLCAR"] = "/tmp/espacio/ahora.json"
        let b = app.webViews.buttons["Borrar Repetidas"].firstMatch
        XCTAssertTrue(b.waitForExistence(timeout: 5), "botón de borrar")
        acerca(b, app); b.tap(); sleep(2); foto("4-confirmar")
        XCTAssertTrue(aviso(["Delete", "Eliminar"], app), "confirmación del sistema")
        for k in 0..<4 { usleep(900_000); foto("4b-animacion\(k)") }
        XCTAssertTrue(hay(app, "Abrir Fotos").waitForExistence(timeout: 60), "aviso de liberado")
        sleep(1); foto("5-listo")
        app.terminate(); app.launch()
        XCTAssertTrue(hay(app, "Listo").waitForExistence(timeout: 240), "segunda búsqueda")
        sleep(3); foto("6-despues")

        // lo del resto del iPhone solo se mira: depende de cada versión de iOS
        let x = app.webViews.buttons["iCloud Drive"].firstMatch
        if x.exists {
            acerca(x, app); foto("6b-resto"); x.tap(); sleep(2); foto("6c-icloud")
            let el = hay(app, "Elegir iCloud Drive")
            if el.exists { el.tap(); sleep(5); foto("6d-selector"); for t in ["Cancel", "Cancelar", "Close", "Cerrar"] { let c = app.buttons[t].firstMatch; if c.exists && c.isHittable { c.tap(); break } }; sleep(2); foto("6e-regreso") }
        }
    }

    /// Optimizar todo: la foto y el video pesados deben volver más ligeros, con su fecha y su lugar, y la original irse
    func test1zOptimizar() throws {
        let app = XCUIApplication()
        app.launchEnvironment["ESPACIO_WEB"] = "http://127.0.0.1:8899/nada/"
        app.launchEnvironment["ESPACIO_VOLCAR"] = "/tmp/espacio/pre-optimizar.json"
        app.launch()
        if hay(app, "Empezar").waitForExistence(timeout: 15) { hay(app, "Empezar").tap(); aviso(["Full Access", "acceso total"], app) }      // por si la primera prueba no alcanzó a darlo
        XCTAssertTrue(hay(app, "Listo").waitForExistence(timeout: 300), "busca")
        sleep(2)
        let t = app.webViews.buttons["Optimizar todo"].firstMatch
        XCTAssertTrue(t.waitForExistence(timeout: 10), "botón Optimizar todo")
        acerca(t, app); foto("9a-todo"); t.tap(); sleep(2); foto("9b-confirma")
        app.launchEnvironment["ESPACIO_VOLCAR"] = "/tmp/espacio/pos-optimizar.json"
        hay(app, "Sí, optimizar").tap(); sleep(1); foto("9c-ligeras")
        let si = aviso(["Delete", "Eliminar"], app, espera: 420)
        if !si { foto("fallo-permiso") }
        XCTAssertTrue(si, "un solo permiso, cuando ya están hechas")
        for k in 0..<3 { usleep(900_000); foto("9d-animacion\(k)") }
        XCTAssertTrue(hay(app, "Listo").waitForExistence(timeout: 240), "vuelve a buscar")
        app.terminate(); app.launch()
        XCTAssertTrue(hay(app, "Listo").waitForExistence(timeout: 240), "abre otra vez")
        sleep(3); foto("9e-despues")
    }

    /// Sin PC: el iPhone vacía Eliminados hablando consigo mismo. El otro lado es de mentira, pero las fotos y su lista son las del simulador
    func test1zzSinPC() throws {
        let app = XCUIApplication()
        app.launchEnvironment["ESPACIO_WEB"] = "http://127.0.0.1:8899/nada/"
        app.launchEnvironment["ESPACIO_TEL"] = "{\"afc\":18101,\"apps\":18102,\"reinicio\":18103}"
        app.launch()
        if hay(app, "Empezar").waitForExistence(timeout: 15) { hay(app, "Empezar").tap(); aviso(["Full Access", "acceso total"], app) }
        XCTAssertTrue(hay(app, "Listo").waitForExistence(timeout: 300), "busca")
        sleep(3); foto("a1-sinpc")
        XCTAssertTrue(hay(app, "Vaciar Eliminados").waitForExistence(timeout: 20), "Depurar sin PC")
        for t in ["Reiniciar", "Fotos de más"] { let q = hay(app, t); if q.exists { acerca(q, app); q.tap(); sleep(1) } }
        let d = app.webViews.buttons["Depurar"].firstMatch
        acerca(d, app); foto("a2-elegido"); d.tap(); sleep(2); foto("a3-confirma")
        hay(app, "Sí, depurar").tap(); sleep(1); foto("a4-va")
        espera(app, "Terminar", 120, "terminó sin PC")
        foto("a5-fin")
    }

    func test2SeActualizaSola() throws {
        let app = XCUIApplication()
        app.launchEnvironment["ESPACIO_WEB"] = "http://127.0.0.1:8899/nueva/"
        app.launch()
        espera(app, "Mi espacio dos", 90, "se cambió sola a la versión nueva")
        sleep(2); foto("7-actualizada")
        app.terminate(); app.launch()
        espera(app, "Mi espacio dos", 30, "la recuerda al volver a abrir")

        // una versión descompuesta: la app debe regresar sola a la buena
        app.terminate()
        app.launchEnvironment["ESPACIO_WEB"] = "http://127.0.0.1:8899/mala/"
        app.launch()
        espera(app, "VERSION MALA", 60, "llegó la mala")
        espera(app, "Mi espacio dos", 60, "regresó a la buena")
        foto("8-regreso")
        app.terminate(); app.launchEnvironment["ESPACIO_WEB"] = "http://127.0.0.1:8899/nada/"; app.launch()
        espera(app, "Mi espacio dos", 30, "sin internet también abre")
    }
}
