import QtQuick

Item{
    id: r
    property var j: ({items:[]})
    Component.onCompleted: {



        app.json=r.j

        app.loadDataAudios()
        app.loadData(0)
    }
    function addItem(url, tit, des){
        let item={}
        item.url=url
        item.tit=tit
        item.des=des
        r.j.items.push(item)
    }
    function addMarc(tit, des, ms){
        let index=r.j.items.length-1
        let marc={}
        marc.titulo=tit
        marc.des=des
        marc.ms=ms//getHmsToMs(aHMSInicio[0], aHMSInicio[1], aHMSInicio[2])
        //marc.msf=getHmsToMs(aHMSFin[0], aHMSFin[1], aHMSFin[2])
        if(!r.j.items[index].marcs){
            r.j.items[index].marcs=[]
        }
        r.j.items[index].marcs.push(marc)
    }
}
