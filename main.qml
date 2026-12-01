import QtQuick
import QtQuick.Controls
import QtCore
import unik.Unik 1.0
import QtMultimedia

Window {
    id: app
    width: Qt.platform.os==='android'?640:608
    height: Qt.platform.os==='android'?480:1080
    visible: true
    //visibility: 'FullScreen'
    title: "Hegel"
    color: 'black'
    property bool appRotated: Qt.platform.os==='android'?Screen.width>Screen.height:Screen.width<Screen.height
    property int fs: !appRotated?width*0.035:height*0.035
    property var json
    property string tempFolder: ''
    property int playingFromCache: -1
    property int positionMin: 0
    property bool descargando: false

    // ---------- Accesibilidad ----------
    // accesibilidad es el objeto que Runik expone a las apps QML
    readonly property bool hayRunik: typeof accesibilidad !== "undefined"
    readonly property bool hayTalkback: hayRunik && accesibilidad.talkback === true
    readonly property bool hayVoz: hayRunik && typeof accesibilidad.decir === "function"
    // El modo exploración está siempre activo (con TalkBack funciona a través de Sombra.qml)
    readonly property bool explorar: true
    readonly property bool reproduciendo: mediaPlayer.playbackState === MediaPlayer.PlayingState
    readonly property bool capaAbierta: xTools.visible || xLog.visible
    property bool iniciado: false       // se pone en true cuando termina el saludo inicial
    property bool cargandoAudio: false  // evita anunciar marcadores mientras se carga un audio
    property string motivoCambio: ''    // se antepone al anuncio del próximo audio
    property int ultimoCuartoDescarga: -1


    Settings {
        id: apps
        property int volumeValue: 100
        property color fontColor: 'white'
        property color backgroundColor: 'black'
    }
    Connections{
        target: qmlErrorLogger
        onMessagesChanged:{
            let msg=qmlErrorLogger.messages[qmlErrorLogger.messages.length-1]
            if(msg.indexOf('Coul not')){
                //log.text+='-->Fallo al cargar: '+msg+'<br>'
            }else{
                log.text+=''+msg+'<br>'
            }
            xLog.visible=true
        }
    }
    Item {
        Unik {
            id: unikObj
            property string cProject: ''
            property string uFilePathDownloaded: ''
            property string uFileNameDownloaded: ''

            onDownloadProgress: function(bytesReceived, bytesTotal) {
                if(!app.descargando){
                    app.ultimoCuartoDescarga=0
                    app.hablar("Descargando el audio. Esperá un momento.")
                }
                app.descargando=true
                let msg=""
                if (bytesTotal > 0) {
                    let percent = (bytesReceived / bytesTotal) * 100;
                    msg="Progreso: " + percent.toFixed(2) + "% (" + bytesReceived + " / " + bytesTotal + " bytes)"
                    console.log(msg);
                    progressBar.value = bytesReceived / bytesTotal;
                    let cuarto=Math.floor(percent/25)
                    if(cuarto>app.ultimoCuartoDescarga && cuarto<4){
                        app.ultimoCuartoDescarga=cuarto
                        app.hablar("Descargado "+(cuarto*25)+" por ciento")
                    }
                } else {
                    msg="Descargando... Bytes recibidos: " + bytesReceived
                    console.log(msg);
                }
            }
            onDownloadFinished: function(success, filePath) {
                app.descargando=false
                let msg=""
                if (success) {
                    let ffn=filePath//+'/'+unikObj.uFileNameDownloaded
                    unikObj.uFilePathDownloaded=filePath
                    mediaPlayer.source='file:/'+unikObj.uFilePathDownloaded
                    mediaPlayer.play()
                    app.hablar("Descarga terminada. Reproduciendo.")
                } else {
                    msg="Error al descargar el archivo ZIP."
                    app.hablar("No se pudo descargar el audio. Revisá la conexión a internet y probá con Recargar, en Herramientas.")
                }
            }
        }


    }

    Item {
        id: xApp
        width: !app.appRotated?parent.width-app.fs:parent.height-app.fs
        height: !app.appRotated?parent.height-app.fs*6:parent.width-app.fs*6
        rotation: !app.appRotated?0:90
        anchors.centerIn: parent
        Rectangle{
            width: app.fs*6
            height: width
            anchors.verticalCenter: parent.verticalCenter
            visible: false
            Text{
                text: 'Ms:'+app.positionMin
                font.pixelSize: app.fs
                anchors.centerIn: parent
            }
            MouseArea{
                anchors.fill: parent
                onClicked: {
                    mediaPlayer.source='file:/'+unikObj.uFilePathDownloaded
                    mediaPlayer.play()
                    log.text+='Reproducciendo: '+(''+mediaPlayer.source).replace(/\//g, '\n\\')
                    xLog.visible=true
                }
            }
        }
        /*Column {
            spacing: app.fs*2
            anchors.top: parent.top
            anchors.topMargin: app.fs*8
            Text {
                text: "" + getMsToString(mediaPlayer.position) + '\n'+getMsToString(mediaPlayer.duration)
                width: progressContainer.width
                color: 'white'
                font.pixelSize: app.fs*2
                wrapMode: Text.WordWrap
                horizontalAlignment: Text.AlignHCenter
                anchors.horizontalCenter: parent.horizontalCenter
            }
        }*/

        // --- Control de volumen: Slider vertical (lateral derecho) ---
        Slider {
            id: volumeTrack
            width: app.fs*3
            height: parent.height-app.fs*2
            z: 10
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            orientation: Qt.Vertical
            from: 0
            to: 100
            stepSize: 1
            padding: 0
            value: apps.volumeValue

            onMoved: app.ponerVolumen(Math.round(value))
            onPressedChanged: if (!pressed) app.hablar("Volumen " + apps.volumeValue + " por ciento")

            // Modo exploración
            property string voz: "Control deslizante, Volumen " + apps.volumeValue + " por ciento. Arrastrá hacia arriba o hacia abajo por el costado derecho para cambiarlo"
            function activar() { app.hablar("Volumen " + apps.volumeValue + " por ciento. Para cambiarlo, arrastrá hacia arriba o hacia abajo por el costado derecho") }
            function subir() { app.cambiarVolumen(10) }
            function bajar() { app.cambiarVolumen(-10) }
            // Arrastre continuo desde el modo exploración (Exploracion.qml):
            // recorrer todo el alto de la franja = de 0 a 100
            property int volumenInicial: 0
            property int ultimaDecena: -1
            function empezarArrastre() { volumenInicial = apps.volumeValue; ultimaDecena = Math.floor(apps.volumeValue / 10) }
            function arrastrar(fraccion) {
                let v = Math.max(0, Math.min(100, Math.round(volumenInicial + fraccion * 100)))
                if (v === apps.volumeValue) return
                app.ponerVolumen(v)
                let d = Math.floor(v / 10)
                if (d !== ultimaDecena) { ultimaDecena = d; app.hablar("" + v) }
            }
            function terminarArrastre() { app.hablar("Volumen " + apps.volumeValue + " por ciento") }

            Accessible.ignored: true

            background: Rectangle {
                x: volumeTrack.leftPadding
                y: volumeTrack.topPadding
                width: volumeTrack.availableWidth
                height: volumeTrack.availableHeight
                color: "gray"
                border.width: 2
                border.color: "white"
                // Parte llena (desde abajo)
                Rectangle {
                    width: parent.width
                    height: volumeTrack.position * parent.height
                    anchors.bottom: parent.bottom
                    color: "#3b6fd8"
                    border.width: 2
                    border.color: "white"
                }
            }
            handle: Rectangle {
                x: volumeTrack.leftPadding
                y: volumeTrack.topPadding + volumeTrack.visualPosition * (volumeTrack.availableHeight - height)
                width: volumeTrack.availableWidth
                height: width
                color: volumeTrack.pressed ? "#ffff99" : "white"
                Text {
                    text: Math.round(volumeTrack.value)
                    color: "black"
                    font.pixelSize: parent.width*0.5
                    font.bold: true
                    anchors.centerIn: parent
                    Accessible.ignored: true
                }
            }
        }

        Column{
            spacing: app.fs
            anchors.verticalCenter: parent.verticalCenter
            ListView {
                id: lvAudios
                width: xApp.width-volumeTrack.width
                height: xApp.height*0.2
                orientation: ListView.Horizontal
                snapMode: ListView.SnapOneItem
                highlightRangeMode: ListView.StrictlyEnforceRange
                z: 5
                rotation: -180

                // Modo exploración
                property string voz: "Lista de audios. " + app.textoAudio(currentIndex) + ". Deslizá hacia la derecha para el siguiente o hacia la izquierda para el anterior. Tocá dos veces para escuchar la descripción"
                function activar() { app.anunciarAudio(currentIndex) }
                function derecha() { app.cambiarAudio(1) }
                function izquierda() { app.cambiarAudio(-1) }

                Accessible.ignored: true

                model: lmAudios
                delegate: Rectangle {
                    width: lvAudios.width
                    height: lvAudios.height
                    color: "#222222"
                    border.color: "white"
                    border.width: 1
                    clip: true
                    rotation: -180
                    Accessible.ignored: true
                    MouseArea{
                        anchors.fill: parent
                        //onDoubleClicked: mediaPlayer.position = posicion
                    }
                    Column {
                        anchors.centerIn: parent
                        spacing: app.fs*0.5

                        Text {
                            text: titulo
                            width: parent.parent.width-app.fs
                            wrapMode: Text.WordWrap
                            horizontalAlignment: Text.AlignHCenter
                            color: "white"
                            font.pixelSize: app.fs*2
                            font.bold: true
                            anchors.horizontalCenter: parent.horizontalCenter
                            Accessible.ignored: true
                        }
                        Text {
                            text: descripcion
                            width: parent.parent.width-app.fs
                            wrapMode: Text.WordWrap
                            horizontalAlignment: Text.AlignHCenter
                            color: "white"
                            font.pixelSize: app.fs*1.2
                            font.bold: true
                            anchors.horizontalCenter: parent.horizontalCenter
                            Accessible.ignored: true
                        }

                        Text {
                            text: "URL: " + url
                            color: "#AAAAAA"
                            font.pixelSize: 18
                            anchors.horizontalCenter: parent.horizontalCenter
                            visible: false
                            Accessible.ignored: true
                        }
                    }
                }

                // Al deslizar y cambiar el elemento seleccionado, actualiza la posición del audio
                onCurrentIndexChanged: {
                    loadData(currentIndex)
                    if(app.iniciado){
                        app.anunciarAudio(currentIndex)
                    }
                }
                ListModel{
                    id: lmAudios
                    function addItem(t, d, u){
                        return{
                            titulo: t,
                            descripcion: d,
                            url: u
                        }

                    }
                }
            }
            Item{
                width: xApp.width-volumeTrack.width   // sin meterse en la franja gris del volumen
                height: volumeTrack.height-lvAudios.height-markersList.height-progressContainer.height-progressBar.height-parent.spacing*4
                anchors.left: parent.left
                /*MouseArea{
                    anchors.fill: parent
                    onDoubleClicked: {
                        mediaPlayer.source=unikObj.uFilePathDownloaded
                        mediaPlayer.play()
                    }
                }*/
                Text {
                    id: txtCentral
                    text: "" + getMsToString(mediaPlayer.position) + '\n'+getMsToString(mediaPlayer.duration)//+"\nP:"+app.playingFromCache
                    width: progressContainer.width
                    color: 'white'
                    font.pixelSize: app.fs*4
                    wrapMode: Text.WordWrap
                    horizontalAlignment: Text.AlignHCenter
                    anchors.centerIn: parent

                    // Modo exploración
                    property string voz: "Control deslizante, Tiempo. " + app.tiempoMinutos() + ". Deslizá hacia la derecha para adelantar 30 segundos o hacia la izquierda para retroceder. Tocá dos veces para saber dónde estás"
                    function activar() { app.hablar(app.dondeEstoy()) }
                    function derecha() { app.saltar(30000) }
                    function izquierda() { app.saltar(-30000) }

                    Accessible.ignored: true
                }
                Button{
                    id: botonHerramientas
                    text: "Recargar"
                    onClicked: {
                        xTools.visible=true
                    }
                    property string voz: "Botón, Herramientas. Para recargar o eliminar el audio"
                    function activar() { xTools.visible=true }
                    Accessible.ignored: true
                }
            }
            Rectangle {
                id: progressContainer
                width: xApp.width-volumeTrack.width
                height: app.fs*4
                border.width: 1
                border.color: 'white'
                anchors.left: parent.left
                color: {
                    if (mediaPlayer.playbackState === MediaPlayer.PlayingState) {
                        return "red";
                    } else if (mediaPlayer.playbackState === MediaPlayer.PausedState) {
                        return "green";
                    } else if (mediaPlayer.mediaStatus === MediaPlayer.LoadedMedia) {
                        return "yellow";
                    } else {
                        return "white";
                    }
                }

                property int porcentaje: (mediaPlayer.duration > 0)
                                         ? Math.floor((mediaPlayer.position / mediaPlayer.duration) * 100)
                                         : 0

                Accessible.ignored: true

                // Color del texto y del ícono según el fondo
                property color colorFrente: (mediaPlayer.playbackState === MediaPlayer.PlayingState
                                             || mediaPlayer.playbackState === MediaPlayer.PausedState) ? "white" : "black"

                // Ícono del estado: ▶ reproduciendo, ❚❚ pausado
                Item {
                    id: iconoEstado
                    width: parent.height*0.6
                    height: width
                    anchors.left: parent.left
                    anchors.leftMargin: parent.height*0.3
                    anchors.verticalCenter: parent.verticalCenter
                    Accessible.ignored: true
                    // Pausado (o detenido): dos barras
                    Row {
                        visible: !app.reproduciendo
                        anchors.centerIn: parent
                        spacing: iconoEstado.width*0.2
                        Rectangle { width: iconoEstado.width*0.3; height: iconoEstado.height; color: progressContainer.colorFrente }
                        Rectangle { width: iconoEstado.width*0.3; height: iconoEstado.height; color: progressContainer.colorFrente }
                    }
                    // Reproduciendo: triángulo
                    Canvas {
                        id: triangulo
                        visible: app.reproduciendo
                        anchors.fill: parent
                        property color c: progressContainer.colorFrente
                        onCChanged: requestPaint()
                        onVisibleChanged: requestPaint()
                        onWidthChanged: requestPaint()
                        onPaint: {
                            let ctx = getContext("2d")
                            ctx.reset()
                            ctx.fillStyle = String(c)
                            ctx.beginPath()
                            ctx.moveTo(width*0.1, 0)
                            ctx.lineTo(width, height/2)
                            ctx.lineTo(width*0.1, height)
                            ctx.closePath()
                            ctx.fill()
                        }
                    }
                }

                Text {
                    Accessible.ignored: true
                    //text: "Reproducido: %" + progressContainer.porcentaje
                    text: {
                        if (mediaPlayer.playbackState === MediaPlayer.PlayingState && !app.descargando) {
                            return "Reproduciendo: %" + progressContainer.porcentaje;
                        } else if (mediaPlayer.playbackState === MediaPlayer.PausedState  && !app.descargando) {
                            return "Pausado: %" + progressContainer.porcentaje;
                        } else if (mediaPlayer.mediaStatus === MediaPlayer.LoadedMedia  && !app.descargando) {
                            return "Preparado: %100";
                        } else {
                            return "Descargando %"+progressContainer.porcentaje;
                        }
                    }
                    color: {
                        if (mediaPlayer.playbackState === MediaPlayer.PlayingState) {
                            return "white";
                        } else if (mediaPlayer.playbackState === MediaPlayer.PausedState) {
                            return "white";
                        } else if (mediaPlayer.mediaStatus === MediaPlayer.LoadedMedia) {
                            return "black";
                        } else {
                            return "black";
                        }
                    }
                    font.pixelSize: parent.height*0.5
                    anchors.centerIn: parent
                    anchors.horizontalCenterOffset: iconoEstado.width*0.75
                }

                Item {
                    id: progressIndicator
                    width: 1
                    height: parent.height
                    x: (mediaPlayer.duration > 0)
                       ? (mediaPlayer.position / mediaPlayer.duration) * (progressContainer.width - width)
                       : 0
                    Rectangle {
                        width: app.fs*0.1
                        height: parent.height
                        anchors.centerIn: parent
                        SequentialAnimation on color {
                            running: true
                            loops: Animation.Infinite

                            ColorAnimation {
                                from: "red"
                                to: "yellow"
                                duration: 200
                            }
                            ColorAnimation {
                                from: "yellow"
                                to: "red"
                                duration: 350
                            }
                        }
                    }
                }
                // Tocar: pausa o reproduce. Deslizar a la derecha / izquierda: adelanta / retrocede.
                MouseArea {
                    id: touchArea
                    anchors.fill: parent
                    z: 10
                    property real startX: 0

                    // Modo exploración
                    property string voz: "Botón, " + (app.reproduciendo ? "Pausar" : "Reproducir") + ". " + app.estadoReproduccion() + ". Tocá dos veces para " + (app.reproduciendo ? "pausar" : "reproducir")
                    function activar() { app.alternarReproduccion() }

                    Accessible.ignored: true

                    onPressed: (mouse) => { startX = mouse.x }
                    onReleased: (mouse) => {
                        var deltaX = mouse.x - startX
                        var ratio = Math.abs(deltaX) / width
                        if (ratio < 0.05) {
                            app.alternarReproduccion()
                            return
                        }
                        var minJump = 10 * 1000
                        var maxJump = 5 * 60 * 1000
                        var jumpTime = Math.min(maxJump, minJump + ratio * (maxJump - minJump))
                        app.saltar(deltaX > 0 ? jumpTime : -jumpTime)
                    }
                }
            }
            Rectangle{
                width: xApp.width-volumeTrack.width   // sin meterse en la franja gris del volumen
                height: progressBar.height
                color: apps.backgroundColor
                anchors.left: parent.left
                visible: app.playingFromCache===2
                Text{
                    id: txtLocal
                    Accessible.ignored: true
                    text: 'Archivo de audio local (Descargado)'
                    font.pixelSize: app.fs
                    color: apps.fontColor
                    anchors.centerIn: parent
                }
            }
            ProgressBar {
                id: progressBar
                width: xApp.width-volumeTrack.width   // sin meterse en la franja gris del volumen
                height: app.fs*2
                anchors.left: parent.left
                from: 0
                to: 1
                value: 0
                visible: app.descargando
                property string voz: "Barra de descarga, " + Math.round(value * 100) + " por ciento"
                Accessible.ignored: true
                //visible: app.playingFromCache===1
                /*Rectangle{
                    color: 'transparent'
                    border.width: 2
                    border.color: apps.fontColor
                    anchors.fill: parent
                    Text{
                        text:  '%'+progressBar.value
                        font.pixelSize: app.fs*0.5
                        color: apps.fontColor
                        anchors.centerIn: parent
                        Rectangle{
                            width: parent.contentWidth+4
                            height: parent.contentHeight
                            color: apps.backgroundColor
                            anchors.centerIn: parent
                            z: parent.z-1
                        }
                    }
                }*/
            }
            // --- ListView Horizontal Inferior ---
            ListView {
                id: markersList
                width: xApp.width-volumeTrack.width
                height: xApp.height*0.3
                orientation: ListView.Horizontal
                snapMode: ListView.SnapOneItem
                highlightRangeMode: ListView.StrictlyEnforceRange
                z: 5
                rotation: -180

                // Modo exploración
                property string voz: "Lista de marcadores. " + app.textoMarcador(currentIndex) + ". Deslizá hacia la derecha para el siguiente o hacia la izquierda para el anterior. Tocá dos veces para ir a este marcador"
                function activar() { app.irAlMarcador(currentIndex) }
                function derecha() { app.cambiarMarcador(1) }
                function izquierda() { app.cambiarMarcador(-1) }

                Accessible.ignored: true

                model: lm
                delegate: Rectangle {
                    width: markersList.width
                    height: markersList.height
                    color: "#222222"
                    border.color: "white"
                    border.width: 1
                    clip: true
                    rotation: -180
                    Accessible.ignored: true
                    MouseArea{
                        anchors.fill: parent
                        onDoubleClicked: {
                            //app.positionMin=posicion
                            app.irAlMarcador(index)
                        }
                    }

                    Column {
                        anchors.centerIn: parent
                        spacing: 10

                        Text {
                            text: titulo
                            width: parent.parent.width-app.fs
                            wrapMode: Text.WordWrap
                            horizontalAlignment: Text.AlignHCenter
                            color: "white"
                            font.pixelSize: app.fs*2
                            font.bold: true
                            anchors.horizontalCenter: parent.horizontalCenter
                            Accessible.ignored: true
                        }
                        Text {
                            text: descripcion
                            width: parent.parent.width-app.fs
                            wrapMode: Text.WordWrap
                            horizontalAlignment: Text.AlignHCenter
                            color: "white"
                            font.pixelSize: app.fs*1.2
                            font.bold: true
                            anchors.horizontalCenter: parent.horizontalCenter
                            Accessible.ignored: true
                        }

                        Text {
                            //text: "Posición: " + (posicion / 1000) + " seg (" + posicion + " ms)"
                            text: "Posición: " + getMsToString((posicion)) + " de " + getMsToString(mediaPlayer.duration)
                            color: "#AAAAAA"
                            font.pixelSize: 18
                            anchors.horizontalCenter: parent.horizontalCenter
                            Accessible.ignored: true
                        }
                    }
                }

                // Al deslizar y cambiar el elemento seleccionado, actualiza la posición del audio
                onCurrentIndexChanged: {
                    if (currentItem && mediaPlayer.duration > 0) {
                        var targetPos = model.get(currentIndex).posicion;
                        //app.positionMin=posicion
                        mediaPlayer.position = Math.min(targetPos, mediaPlayer.duration);
                    }
                    if (app.iniciado && !app.cargandoAudio && currentIndex >= 0 && currentIndex < lm.count) {
                        app.anunciarMarcador(currentIndex)
                    }
                }
                ListModel{
                    id: lm
                    function addItem(t, d, ms){
                        return{
                            titulo: t,
                            descripcion: d,
                            posicion: ms
                        }

                    }
                }
            }
        }
        MediaPlayer {
            id: mediaPlayer
            audioOutput: AudioOutput {
                id: audioOutput
                volume: apps.volumeValue / 100.0
            }
            onPositionChanged:{
                if(mediaPlayer.position<app.positionMin){
                    mediaPlayer.position=app.positionMin
                }
            }
            onPlaybackStateChanged: {
                    if (playbackState === MediaPlayer.StoppedState) {
                        if (position > 0 && position >= duration) {
                            console.log("¡Llegó al final de la reproducción!")
                            if(lvAudios.currentIndex<lvAudios.model.count-1){
                                app.motivoCambio='Terminó el audio. '
                                lvAudios.currentIndex++
                            }else{
                                app.hablar('Terminó el último audio. Ya escuchaste todos.')
                            }
                        }
                    }
                }
            autoPlay: true
        }
        MediaPlayer {
            id: mediaPlayerSys
            audioOutput: AudioOutput {
                id: audioOutputSys
                volume: apps.volumeValue / 100.0
            }
            autoPlay: true
        }

        Rectangle{
            id: xTools
            color: 'black'
            width: xApp.width//-volumeHandle.width
            height: xApp.height
            anchors.centerIn: parent
            visible: false
            onVisibleChanged: {
                if(visible){
                    app.hablar("Herramientas. Hay tres botones: Recargar el audio, Eliminar el audio, y Listo para volver al reproductor.")
                }
            }
            // Tapa la pantalla: los toques no pasan al reproductor de abajo
            MouseArea{
                anchors.fill: parent
            }
            Column{
                spacing: app.fs
                anchors.centerIn: parent
                Text{
                    id: txtHerramientas
                    Accessible.ignored: true
                    text: "Herramientas"
                    font.pixelSize: app.fs*1.5
                    color: apps.fontColor
                }
                Button{
                    id: botonRecargar
                    Accessible.ignored: true
                    text: "Recargar"
                    font.pixelSize: app.fs*1.5
                    anchors.horizontalCenter: parent.horizontalCenter
                    property string voz: "Botón, Recargar. Borra el audio guardado y lo vuelve a descargar"
                    function activar() { clicked() }
                    onClicked: {
                        app.hablar("Recargando el audio")
                        let fp=(""+mediaPlayer.source).replace('file:', '')
                        let fe=unikObj.fileExist(fp)
                        let del=false
                        if(fe){
                            del=unikObj.deleteFile(fp)
                        }
                        if(del){

                            let item=app.json.items[lvAudios.currentIndex]
                            let m0=item.url.split('/')
                            app.playingFromCache=1
                            progressBar.visible=true
                            unikObj.uFileNameDownloaded=m0[m0.length-1]
                            let descargado=unikObj.downloadGitHubZip(item.url, m0[m0.length-1]);
                            if(descargado){
                                mediaPlayer.source='file://'+unikObj.getPath(2)+'/'+m0[m0.length-1]
                            }else{
                                log.text+='Ha fallado la descarga del audio: '+item.url+'\n'
                                xLog.visible=true
                                return
                            }
                            mediaPlayer.play()

                            //log.text+='Archivo eliminado: '+fp+'\n'
                            //log.text+='Descargar : '+item.url+'\n'
                            //xLog.visible=true
                        }else{
                            app.hablar("No hay un audio guardado para recargar")
                        }
                    }
                }
                Button{
                    id: botonEliminar
                    Accessible.ignored: true
                    text: "Eliminar Audio"
                    font.pixelSize: app.fs*1.5
                    anchors.horizontalCenter: parent.horizontalCenter
                    property string voz: "Botón, Eliminar audio. Borra del teléfono el audio guardado"
                    function activar() { clicked() }
                    onClicked: {
                        mediaPlayer.stop()
                        let fp=(""+mediaPlayer.source).replace('file:', '')
                        let fe=unikObj.fileExist(fp)
                        let del=false
                        if(fe){
                            del=unikObj.deleteFile(fp)
                        }
                        if(del){
                            log.text+='Archivo eliminado: '+fp+'\n'
                            xLog.visible=true
                            app.hablar("Audio eliminado")
                        }else{
                            app.hablar("No había un audio guardado para eliminar")
                        }
                    }
                }
                Button{
                    id: botonListo
                    Accessible.ignored: true
                    text: "Listo"
                    anchors.horizontalCenter: parent.horizontalCenter
                    property string voz: "Botón, Listo. Cierra las herramientas y vuelve al reproductor"
                    function activar() { clicked() }
                    onClicked: {
                        xTools.visible=false
                        app.hablar("Volviste al reproductor")
                    }
                }
            }
        }
        Rectangle{
            id: xLog
            color: 'black'
            width: xApp.width-volumeTrack.width
            height: xApp.height
            anchors.centerIn: parent
            visible: false
            Timer{
                id: tHideLog
                running: parent.visible
                repeat: false
                interval: 3000
                onTriggered: parent.visible=false


            }
            MouseArea{
                anchors.fill: parent
                onClicked: xLog.visible=false
            }
            Text{
                id: log
                Accessible.ignored: true
                width: parent.width-app.fs
                color: 'white'
                wrapMode: Text.WordWrap
                font.pixelSize: app.fs*2
                anchors.centerIn: parent
            }
            Button{
                id: botonCerrarLog
                Accessible.ignored: true
                text: "Cerrar"
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                onClicked: xLog.visible=false
                property string voz: "Botón, Cerrar mensajes"
                function activar() { clicked() }
            }
        }
    }
    Marcadores{}

    // Modo exploración (sin TalkBack): ver Exploracion.qml
    Exploracion{
        id: exploracion
        activo: app.explorar
        raiz: xApp
        respaldo: app.capaAbierta ? null : touchArea
        zonaVertical: app.capaAbierta ? null : volumeTrack
        principal: app
        fs: app.fs
    }

    // ---------- Capa de TalkBack ----------
    // Sombras invisibles y sin girar de cada control (ver Sombra.qml): así TalkBack
    // encuentra los controles al pasar el dedo aunque las listas o la app estén giradas.
    // El orden de acá es el orden en el que TalkBack los recorre al deslizar a los costados.
    Item {
        id: capaTalkback
        anchors.fill: parent
        z: 60

        // --- Reproductor ---
        Sombra { de: lvAudios; activa: !app.capaAbierta; exploracion: exploracion; Accessible.role: Accessible.Slider }
        Sombra { de: botonHerramientas; activa: !app.capaAbierta; exploracion: exploracion; Accessible.role: Accessible.Button }
        Sombra { de: txtCentral; activa: !app.capaAbierta; exploracion: exploracion; Accessible.role: Accessible.Slider }
        Sombra { de: touchArea; activa: !app.capaAbierta; exploracion: exploracion; Accessible.role: Accessible.Button }
        Sombra { de: progressBar; activa: !app.capaAbierta && app.descargando; exploracion: exploracion; Accessible.role: Accessible.ProgressBar }
        Sombra { de: txtLocal; activa: !app.capaAbierta; exploracion: exploracion; Accessible.role: Accessible.StaticText }
        Sombra { de: markersList; activa: !app.capaAbierta; exploracion: exploracion; Accessible.role: Accessible.Slider }
        Sombra { de: volumeTrack; activa: !app.capaAbierta; exploracion: exploracion; Accessible.role: Accessible.Slider }

        // --- Herramientas (solo se ven con Herramientas abierta) ---
        Sombra { de: txtHerramientas; exploracion: exploracion; Accessible.role: Accessible.StaticText }
        Sombra { de: botonRecargar; exploracion: exploracion; Accessible.role: Accessible.Button }
        Sombra { de: botonEliminar; exploracion: exploracion; Accessible.role: Accessible.Button }
        Sombra { de: botonListo; exploracion: exploracion; Accessible.role: Accessible.Button }

        // --- Mensajes ---
        Sombra { de: log; exploracion: exploracion; Accessible.role: Accessible.StaticText }
        Sombra { de: botonCerrarLog; exploracion: exploracion; Accessible.role: Accessible.Button }
    }

    // Saludo inicial: se dice una vez, cuando ya están cargados los audios
    Timer{
        id: tInicio
        running: true
        interval: 1500
        onTriggered: {
            let g='Hegel, reproductor de audios. '
            g+='Pasá un dedo por la pantalla para escuchar qué hay. Tocá dos veces para activar. Para pausar o reproducir, usá la barra de color que está abajo del tiempo. En las listas de audios y de marcadores, y en el tiempo, deslizá hacia los costados para cambiar. Para el volumen, deslizá hacia arriba o hacia abajo por el costado derecho. Con TalkBack, deslizá con dos dedos. '
            g+=app.textoAudio(lvAudios.currentIndex)+'.'
            app.iniciado=true
            app.hablar(g)
        }
    }

    // Teclado (computadora, teclado bluetooth o control remoto)
    Shortcut { sequence: 'Space'; onActivated: app.alternarReproduccion() }
    Shortcut { sequence: 'Right'; onActivated: app.saltar(30000) }
    Shortcut { sequence: 'Left'; onActivated: app.saltar(-30000) }
    Shortcut { sequence: 'Up'; onActivated: app.cambiarVolumen(10) }
    Shortcut { sequence: 'Down'; onActivated: app.cambiarVolumen(-10) }
    Shortcut { sequence: 'PgDown'; onActivated: app.cambiarAudio(1) }
    Shortcut { sequence: 'PgUp'; onActivated: app.cambiarAudio(-1) }
    Shortcut { sequence: 'Ctrl+Right'; onActivated: app.cambiarMarcador(1) }
    Shortcut { sequence: 'Ctrl+Left'; onActivated: app.cambiarMarcador(-1) }
    Shortcut { sequence: 'I'; onActivated: app.hablar(app.dondeEstoy()) }


//    Rectangle {
//        id: testTalkBackBtn
//        width: 320
//        height: 140
//        x: 40
//        y: 40
//        z: 999
//        radius: 8

//        property bool activeState: false
//        color: activeState ? "#2e7d32" : "#1e88e5"

//        signal pressedAction()

//        onPressedAction: {
//            activeState = !activeState
//            console.log("Activado:", activeState)
//        }

//        Text {
//            anchors.centerIn: parent
//            text: "Boton de prueba"
//            color: "white"
//            font.pixelSize: 28
//            Accessible.ignored: true
//        }

//        MouseArea {
//            anchors.fill: parent
//            hoverEnabled: true
//            onEntered: l('Entró!')
//            onExited: l('Salió!')
//            onClicked: testTalkBackBtn.pressedAction()
//        }

//        Accessible.role: Accessible.Button
//        Accessible.name: "Boton de prueba"
//        Accessible.description: "Toca dos veces para cambiar color"
//        Accessible.focusable: true
//        Accessible.onPressAction: {
//            testTalkBackBtn.pressedAction()
//        }
//    }

//    Button {
//        id: testNativeBtn
//        text: "Probar TalkBack"
//        x: 40
//        y: 40
//        z: 999
//        width: 320
//        height: 120

//        font.pixelSize: 26

//        Accessible.role: Accessible.Button
//        Accessible.name: "Probar TalkBack"
//        Accessible.description: "Toca dos veces para probar TalkBack"
//        Accessible.focusable: true
//        Accessible.onPressAction: {
//            l("onPressAction disparado en Button!")
//            clicked()
//        }

//        onClicked: {
//            l("onClicked disparado en Button!")
//        }
//    }

    Shortcut {
        sequence: 'Esc'
        onActivated: {
            if(xLog.visible){
                xLog.visible=false
                return
            }
            Qt.quit()
        }
    }
    function l(t){
        log.text+=t+'\n'
        xLog.visible=true
    }

    // ---------- Voz y accesibilidad ----------

    // Habla por el mejor medio disponible
    function hablar(t) {
        exploracion.dicho = t
        console.log("Voz: " + t)
        if (hayTalkback) { accesibilidad.anunciar(t); return }   // TalkBack lo lee
        if (hayVoz) { accesibilidad.decir(t); return }            // voz propia de Runik
        try { xApp.Accessible.announce(t) } catch (e) {}          // Qt 6.8+ (solo con lector de pantalla)
    }

    // Texto de los datos preparado para la voz: sin saltos de línea, sin barras
    // y en minúsculas (así las palabras en mayúsculas no se deletrean)
    function limpiar(t) {
        return String(t || '').replace(/\n/g, '. ').replace(/\//g, ' de ').toLowerCase()
    }

    // 200000 ms -> "3 minutos 20 segundos"
    function tiempoHablado(ms) {
        if (isNaN(ms) || ms < 0) ms = 0
        let s = Math.floor(ms / 1000)
        let h = Math.floor(s / 3600), m = Math.floor((s % 3600) / 60), sg = s % 60
        let p = []
        if (h > 0) p.push(h + (h === 1 ? ' hora' : ' horas'))
        if (m > 0) p.push(m + (m === 1 ? ' minuto' : ' minutos'))
        if (sg > 0 || p.length === 0) p.push(sg + (sg === 1 ? ' segundo' : ' segundos'))
        return p.join(' ')
    }

    // Tiempo redondeado a minutos (para nombres que TalkBack puede releer)
    function tiempoMinutos() {
        if (mediaPlayer.duration <= 0) return 'El audio todavía no está listo'
        let m = Math.floor(mediaPlayer.position / 60000)
        let t = Math.max(1, Math.round(mediaPlayer.duration / 60000))
        return 'Minuto ' + m + ' de ' + t
    }

    function estadoReproduccion() {
        if (descargando) return 'Descargando el audio'
        if (mediaPlayer.playbackState === MediaPlayer.PlayingState) return 'Reproduciendo'
        if (mediaPlayer.playbackState === MediaPlayer.PausedState) return 'Pausado'
        return 'Detenido'
    }

    function textoAudio(i) {
        if (i < 0 || i >= lmAudios.count) return 'No hay audios cargados'
        return 'Audio ' + (i + 1) + ' de ' + lmAudios.count + ': ' + limpiar(lmAudios.get(i).titulo)
    }

    function textoMarcador(i) {
        if (i < 0 || i >= lm.count) return 'Este audio no tiene marcadores'
        let m = lm.get(i)
        return 'Marcador ' + (i + 1) + ' de ' + lm.count + ': ' + limpiar(m.titulo) + '. Empieza en ' + tiempoHablado(m.posicion)
    }

    // Marcador en el que está la reproducción ahora
    function marcadorActual() {
        let r = -1
        for (let i = 0; i < lm.count; i++) {
            if (lm.get(i).posicion <= mediaPlayer.position) r = i
        }
        return r
    }

    function dondeEstoy() {
        let t = estadoReproduccion() + '. ' + textoAudio(lvAudios.currentIndex) + '. '
        let mi = marcadorActual()
        if (mi >= 0) t += 'Tema: ' + limpiar(lm.get(mi).titulo) + '. '
        if (mediaPlayer.duration > 0) {
            t += 'Vas por ' + tiempoHablado(mediaPlayer.position) + ' de ' + tiempoHablado(mediaPlayer.duration) + '. '
        }
        t += 'Volumen ' + apps.volumeValue + ' por ciento.'
        return t
    }

    function anunciarAudio(i) {
        if (i < 0 || i >= lmAudios.count) return
        let t = motivoCambio + textoAudio(i)
        let d = limpiar(lmAudios.get(i).descripcion)
        if (d !== '') t += '. ' + d
        motivoCambio = ''
        hablar(t)
    }

    function anunciarMarcador(i) {
        if (i < 0 || i >= lm.count) return
        let t = textoMarcador(i)
        let d = limpiar(lm.get(i).descripcion)
        if (d !== '') t += '. ' + d
        hablar(t)
    }

    function alternarReproduccion() {
        if (mediaPlayer.playbackState === MediaPlayer.PlayingState) {
            mediaPlayer.pause()
            let t = 'Pausado'
            if (mediaPlayer.duration > 0) t += '. Vas por ' + tiempoHablado(mediaPlayer.position) + ' de ' + tiempoHablado(mediaPlayer.duration)
            hablar(t)
        } else {
            mediaPlayer.play()
            hablar('Reproduciendo')
        }
    }

    // Adelanta (ms positivo) o retrocede (ms negativo)
    function saltar(ms) {
        if (mediaPlayer.duration <= 0) { hablar('El audio todavía no está listo'); return }
        let antes = mediaPlayer.position
        let nueva = Math.max(app.positionMin, Math.min(mediaPlayer.duration, antes + ms))
        mediaPlayer.position = nueva
        let d = Math.abs(nueva - antes)
        if (d < 1000) { hablar(ms > 0 ? 'Ya estás al final del audio' : 'Ya estás al principio del audio'); return }
        hablar((ms > 0 ? 'Adelantaste ' : 'Retrocediste ') + tiempoHablado(d) + '. Vas por ' + tiempoHablado(nueva) + ' de ' + tiempoHablado(mediaPlayer.duration))
    }

    // Pone el volumen (0 a 100) en todos lados: ajuste guardado, audio y slider
    function ponerVolumen(v) {
        v = Math.max(0, Math.min(100, Math.round(v)))
        apps.volumeValue = v
        audioOutput.volume = v / 100.0
        audioOutputSys.volume = v / 100.0
        if (Math.round(volumeTrack.value) !== v) volumeTrack.value = v
    }

    // d en puntos de porcentaje (10 = sube 10 %)
    function cambiarVolumen(d) {
        let v = Math.max(0, Math.min(100, apps.volumeValue + d))
        if (v === apps.volumeValue) { hablar(v === 0 ? 'El volumen ya está al mínimo' : 'El volumen ya está al máximo'); return }
        ponerVolumen(v)
        hablar('Volumen ' + v + ' por ciento')
    }

    function cambiarAudio(d) {
        let i = lvAudios.currentIndex + d
        if (i < 0) { hablar('Ya estás en el primer audio'); return }
        if (i >= lmAudios.count) { hablar('Ya estás en el último audio'); return }
        lvAudios.currentIndex = i   // carga el audio y lo anuncia (onCurrentIndexChanged)
    }

    // Va al marcador anterior o siguiente según lo que se está escuchando ahora
    function cambiarMarcador(d) {
        if (lm.count === 0) { hablar('Este audio no tiene marcadores'); return }
        let base = marcadorActual()
        let i = base < 0 ? (d > 0 ? 0 : -1) : base + d
        if (i < 0) { hablar('Ya estás en el primer marcador'); return }
        if (i >= lm.count) { hablar('Ya estás en el último marcador'); return }
        if (i === markersList.currentIndex) irAlMarcador(i)
        else markersList.currentIndex = i   // salta y lo anuncia (onCurrentIndexChanged)
    }

    function irAlMarcador(i) {
        if (i < 0 || i >= lm.count) { hablar('Este audio no tiene marcadores'); return }
        if (mediaPlayer.duration > 0) {
            mediaPlayer.position = Math.min(lm.get(i).posicion, mediaPlayer.duration)
        }
        anunciarMarcador(i)
    }
    function loadDataAudios(){
        lmAudios.clear()
        for(var i=0;i<app.json.items.length;i++){
            lmAudios.append(lmAudios.addItem(app.json.items[i].tit, app.json.items[i].des,  app.json.items[i].url))
        }
    }
    function loadData(index){
        app.cargandoAudio=true
        lm.clear()
        let item=app.json.items[index]
        let m0=item.url.split('/')
        if(index===0){
            app.positionMin=item.marcs[0].ms
        }else{
            app.positionMin=0
        }
        if(unikObj.fileExist(unikObj.getPath(2)+'/'+m0[m0.length-1])){
            mediaPlayer.source='file://'+unikObj.getPath(2)+'/'+m0[m0.length-1]
            app.playingFromCache=2
        }else{
            app.playingFromCache=1
            progressBar.visible=true
            unikObj.uFileNameDownloaded=m0[m0.length-1]
            let descargado=unikObj.downloadGitHubZip(item.url, m0[m0.length-1]);
            if(descargado){
                mediaPlayer.source='file://'+unikObj.getPath(2)+'/'+m0[m0.length-1]
            }else{
                mediaPlayer.source='file://'+unikObj.getPath(2)+'/'+m0[m0.length-1]
            }
            mediaPlayer.play()
        }
        for(var i=0;i<item.marcs.length;i++){
            let marc=item.marcs[i]
            lm.append(lm.addItem(marc.titulo, marc.des,marc.ms))
        }
        app.cargandoAudio=false
    }
    function getMsToString(ms) {
        if (isNaN(ms) || ms < 0) {
            return "00:00:00";
        }

        // Convertir milisegundos a segundos totales
        var totalSeconds = Math.floor(ms / 1000);

        // Calcular horas, minutos y segundos restables
        var hours = Math.floor(totalSeconds / 3600);
        var minutes = Math.floor((totalSeconds % 3600) / 60);
        var seconds = totalSeconds % 60;

        // Formatear a 2 dígitos con cero inicial
        var hStr = hours.toString().padStart(2, '0');
        var mStr = minutes.toString().padStart(2, '0');
        var sStr = seconds.toString().padStart(2, '0');

        return hStr + ":" + mStr + ":" + sStr;
    }
    function getHmsToMs(hours, minutes, seconds) {
        var h = hours || 0;
        var m = minutes || 0;
        var s = seconds || 0;

        return ((h * 3600) + (m * 60) + s) * 1000;
    }
}
