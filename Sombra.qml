import QtQuick

// Sombra accesible: copia invisible y SIN GIRAR de un control, solo para TalkBack.
//
// Por qué: Qt calcula el rectángulo de accesibilidad de un elemento tomando su
// esquina (0,0) ya girada y sumándole el ancho y alto SIN girar. En los elementos
// con rotation (las listas de Hegel tienen -180, y toda la app gira 90° cuando la
// pantalla está horizontal) ese rectángulo queda en otro lugar de la pantalla, y
// TalkBack no encuentra el control al pasar el dedo.
//
// La sombra se ubica exactamente donde se VE el control (mapToItem sí tiene en
// cuenta el giro) y lleva las propiedades Accessible. El control real va con
// Accessible.ignored: true.
//
// Uso:
//   Sombra { de: miControl; Accessible.role: ...; Accessible.name: ...; Accessible.onPressAction: ... }
//
// No dibuja nada ni recibe toques: sin TalkBack no cambia nada.

Item {
    id: s
    property Item de: null        // control real
    property bool activa: true    // false para ocultarla (por ejemplo, con Herramientas abierta)

    visible: activa && de !== null && de.visible
    Accessible.focusable: true

    function ubicar() {
        if (!de || !parent) return
        let r = de.mapToItem(parent, 0, 0, de.width, de.height)
        x = r.x; y = r.y
        width = Math.max(1, r.width)
        height = Math.max(1, r.height)
    }

    Component.onCompleted: ubicar()
    onVisibleChanged: if (visible) ubicar()

    Connections {
        target: s.de
        function onXChanged() { s.ubicar() }
        function onYChanged() { s.ubicar() }
        function onWidthChanged() { s.ubicar() }
        function onHeightChanged() { s.ubicar() }
    }

    // Por si se mueve algo de más arriba (giro de la pantalla, cambio de tamaño)
    Timer {
        interval: 500
        repeat: true
        running: s.visible
        onTriggered: s.ubicar()
    }
}
