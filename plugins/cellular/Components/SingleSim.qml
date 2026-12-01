/*
 * Copyright (C) 2014-2016 Canonical Ltd
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License version 3 as
 * published by the Free Software Foundation.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program.  If not, see <http://www.gnu.org/licenses/>.
 *
 * Authors:
 * Jonas G. Drange <jonas.drange@canonical.com>
 *
*/
import QtQuick 2.4
import SystemSettings 1.0
import Lomiri.Connectivity 1.0
import SystemSettings.ListItems 1.0 as SettingsListItems
import Lomiri.Components 1.3
import Lomiri.SystemSettings.Network 1.0
import "../i18nd.js" as I18nd

Column {

    objectName: "singleSim"
    id: singlesim

    property var sim

    /*  @sim a Sim.qml component containing libqofono bindings
        @prevOnlineModem path to modem that was online before this event */
    signal umtsModemChanged (var sim, string prevOnlineModem);

    property var currentSim: null
    // The one SIM with a card: every modem has a SIM object, card or no card
    // (the T70 Pro has two slots), so an empty slot is a SIM that is not
    // present, not a missing object. Falls back to the indicator's choice.
    function pickSim() {
        var found = null;
        for (var i = 0; i < sortedModems.count; i++) {
            var sim = sortedModems.get(i).Sim;
            if (sim && sim.Present) {
                found = sim;
                break;
            }
        }
        if (!found && Connectivity.simForMobileData)
            found = Connectivity.simForMobileData;
        currentSim = found;
        if (found && Connectivity.simForMobileData !== found)
            Connectivity.simForMobileData = found;
    }
    Component.onCompleted: pickSim()
    Connections {
        target: sortedModems
        function onCountChanged() { singlesim.pickSim() }
    }
    Connections {
        target: Connectivity
        function onSimForMobileDataChanged() { singlesim.pickSim() }
    }

    SortFilterModel {
        id: sortedModems
        model: Connectivity.modems
        sort.property: "Index"
        sort.order: Qt.AscendingOrder
    }
    SettingsListItems.Standard {
        id: selector
        text: I18nd.tr("Cellular data:")
        Switch {
            id: dataSwitch
            objectName: "data"
            checked: Connectivity.mobileDataEnabled
            enabled: singlesim.currentSim !== null
            onTriggered: {
                Connectivity.mobileDataEnabled = checked
                /*
                 * We do this binding here to workaround bug:
                 * https://bugs.launchpad.net/ubuntu/+source/ubuntu-ui-toolkit/+bug/1494387
                 *
                 * The bug causes the checked binding to be overridden if plain onTriggered is used.
                 */
                checked = Qt.binding(function() {
                    return Connectivity.mobileDataEnabled
                })
            }
        }
    }

    SettingsListItems.Standard {
        id: dataRoamingItem
        text: I18nd.tr("Data roaming")
        Switch {
            id: roaming
            objectName: "roaming"
            enabled: singlesim.currentSim !== null && dataSwitch.checked
            checked: singlesim.currentSim ? singlesim.currentSim.DataRoamingEnabled : false
            function trigger() {
                if (singlesim.currentSim)
                    singlesim.currentSim.DataRoamingEnabled = !checked
            }
        }
    }

    SettingsListItems.StandardProgression{
        text: I18nd.tr("Data usage statistics")
        visible: showAllUI
    }

    SettingsListItems.SingleValueProgression {
        text: I18nd.tr("Carrier & APN");
        id: chooseCarrier
        objectName: "carrierApnEntry"
        value: sim.netReg.name || ""
        onClicked: pageStack.addPageToNextColumn(root,
            Qt.resolvedUrl("../PageCarrierAndApn.qml"), { sim: sim })
    }

    // The mobile data connection's status, metered and DNS servers
    // (lomiri-system-settings' Lomiri.SystemSettings.Network).
    SettingsListItems.StandardProgression {
        objectName: "mobileDataSettingsEntry"
        text: I18nd.tr("Mobile data settings")
        onClicked: pageStack.addPageToNextColumn(root, mobileDataPage)
    }

    Component {
        id: mobileDataPage
        MobileDataSettingsPage {}
    }

    RadioSingleSim {
        id: radio
        anchors { left: parent.left; right: parent.right }
        visible: radio.enabled
    }
}
