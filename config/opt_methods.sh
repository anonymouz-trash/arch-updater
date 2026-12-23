#!/usr/bin/env bash

opt_chaotic(){
    clear
    draw_logo
    echo -e "\n${white}[+] ${blue}Installing or updating Chaotic AUR repository...${nocolor}\n"
    if [ "$(pacman -Qe chaotic-keyring 2> /dev/null | wc -l)" -ge 1 ] ; then
        read -p "Already installed! Do you want to (r)emove it? [r/N] " input
        if [[ ${input} == "r" ]]; then
            sudo pacman -Rsnc chaotic-keyring chaotic-mirrorlist
            sudo sed -i "s/\[chaotic-aur\]//g" /etc/pacman.conf
            sudo sed -i "s/Include = /etc/pacman.d\/chaotic-mirrorlist//g" /etc/pacman.conf
        fi
        sudo pacman -Sy
        return
    else
        echo -e "${blue}Please copy the key after\n\n${magenta}pacman-key --recv-key${blue} or ${magenta}pacman-key --lsign-key\n\n${blue}on the next webpage and paste it in here.${nocolor}\n"
        read -p "Press any key to resume ..."
        xdg-open https://aur.chaotic.cx/docs
        read -p "Enter key: " key_keyserver
        sudo pacman-key --recv-key ${key_keyserver} --keyserver keyserver.ubuntu.com
		sudo pacman-key --lsign-key ${key_keyserver}
		sudo pacman -U 'https://cdn-mirror.chaotic.cx/chaotic-aur/chaotic-keyring.pkg.tar.zst' 'https://cdn-mirror.chaotic.cx/chaotic-aur/chaotic-mirrorlist.pkg.tar.zst'
		echo "[chaotic-aur]" | sudo tee -a /etc/pacman.conf > /dev/null
		echo "Include = /etc/pacman.d/chaotic-mirrorlist" | sudo tee -a /etc/pacman.conf > /dev/null
		sudo pacman -Sy
    fi
    echo
    read -p "Press any key to resume ..."
}

opt_cachyos(){
    clear
    draw_logo
    echo -e "\n${white}[+] ${blue}Installing or updating CachyOS repository...${nocolor}\n"

    cd ~/.cache/arch-updater
    if [ "$(pacman -Qe cachyos-keyring 2> /dev/null | wc -l)" -ge 1 ] ; then
        read -p "Already installed! Do you want to (r)emove it? [r/N] " input
        if [[ ${input} == "r" ]]; then
            sudo ./cachyos-repo/cachyos-repo.sh --remove
        fi
    else
        curl https://mirror.cachyos.org/cachyos-repo.tar.xz -o cachyos-repo.tar.xz
        tar xvf cachyos-repo.tar.xz
        sudo ./cachyos-repo/cachyos-repo.sh --install
    fi
    echo
    read -p "Press any key to resume ..."
}

opt_packages(){
    clear
    draw_logo
    echo -e "\n${white}[+] ${blue}Installing additional packages...${nocolor}\n"


    read -p 'Do you want to edit pacman package list before installing? [y/N] ' input
    if [[ ${input} == "y" ]]; then
        nano ./assets/opt_pkglist-pacman
    fi
    sudo pacman -S --needed - < <(grep -Ev '^[[:space:]]*(#|$)' ./assets/opt_pkglist-pacman)

    read -p 'Do you want to install additional yay packages? [y/N] ' input
    if [[ ${input} == "y" ]]; then
        if [[ ${app_yay} == "0" ]]; then
            install_yay
        fi
        read -p 'Do you want to edit yay package list before installing? [y/N] ' input
        if [[ ${input} == "y" ]]; then
            nano ./assets/opt_pkglist-yay
        fi
        yay -S --needed - < <(grep -Ev '^[[:space:]]*(#|$)' ./assets/opt_pkglist-yay)
    fi

    read -p 'Do you want to install additional CachyOS packages? [y/N] ' input
    if [[ ${input} == "y" ]]; then
        read -p 'Do you want to edit CachyOS package list before installing? [y/N] ' input
        if [[ ${input} == "y" ]]; then
            nano ./assets/opt_pkglist-cachyos
        fi
        sudo pacman -S --needed - < <(grep -Ev '^[[:space:]]*(#|$)' ./assets/opt_pkglist-cachyos)
    fi
    echo
    read -p "Press any key to resume ..."
}

opt_archgaming(){
    clear
    draw_logo
    echo -e "\n${white}[+] ${blue}Launching archgaming script...${nocolor}\n"

    cd ~/.cache/arch-updater
    if [ -d archgaming ]; then
        cd archgaming
        git pull
        sudo -E ./gaming.sh
    else
        git clone https://github.com/xi-Rick/archgaming.git
        cd archgaming
        sudo -E ./gaming.sh
    fi
    if ! pacman -Q gamescope &> /dev/null ; then
        echo
        read -p "Do you want to install Valve's upscaler gamescope? [y/N] " input
        echo
        if [[ ${input} == "y" ]]; then
            sudo pacman -S --needed gamescope
        fi
    fi
    echo
    echo "For some services like Battle.net it's important to have a correct '/etc/hosts'-file, so ..."
    echo "What's your local domain? E.g. for Fritz!Box users 'fritz.box' is common. "
    read -p "If you just press Enter 'localdomain' would be set: " input
    if [[ ${input} == "" ]]; then
        LOCALDOMAIN=localdomain
    else
        LOCALDOMAIN=${input}
    fi
    echo "[+] Write: 127.0.0.1  localhost       $(hostnamectl hostname).$LOCALDOMAIN $(hostnamectl hostname) >> /etc/hosts"
    if grep -q "127.0.0.1" "/etc/hosts"; then
        sudo sed -i "s/.*127.0.0.1.*/127.0.0.1  localhost       $(hostnamectl hostname).$LOCALDOMAIN $(hostnamectl hostname)/g" /etc/hosts
    else
        echo "127.0.0.1 localhost       $(hostnamectl hostname).${LOCALDOMAIN}  $(hostnamectl hostname)" | sudo tee -a /etc/hosts > /dev/null
    fi
    echo
    read -p "Press any key to resume ..."
}

opt_nsl(){
    clear
    draw_logo
    echo -e "\n${white}[+] ${blue}Launch NonSteamLaunchers On Steam Deck...${nocolor}\n"
    echo -e "${white}Don't worry this also works on Desktops. ;-)${nocolor}"

    cd ~/.cache/arch-updater
    if [ -d NonSteamLaunchers-On-Steam-Deck ]; then
        cd NonSteamLaunchers-On-Steam-Deck
        git pull
        ./NonSteamLaunchers.sh
    else
        git clone https://github.com/moraroy/NonSteamLaunchers-On-Steam-Deck.git
        cd NonSteamLaunchers-On-Steam-Deck
        ./NonSteamLaunchers.sh
    fi
    echo
    read -p "Press any key to resume ..."
}

opt_fonts(){
    clear
    draw_logo
    echo -e "\n${white}[+] ${blue}Installing additional Windows fonts...${nocolor}\n"

    if [[ ${app_yay} == "0" ]]; then
            install_yay
    fi
    yay -S --needed ttf-ms-win10-auto
    yay -S --needed ttf-ms-win11-auto
    echo
    read -p "Press any key to resume ..."
}

opt_wireguard(){
    clear
    draw_logo
    echo -e "\n${white}[+] ${blue}Copy wireguard activate/deactivate script to ${app_home}/local/bin/wireguard-vpn${nocolor}\n"
    cd ${SCRIPT_DIR}
    if [ -f "${app_home}/.local/bin/wireguard-vpn" ]; then
        read -r -p 'WireGuard script already exists! Do you want to remove it? [y/N] ' input
        if [[ "${input}" == "y" ]]; then
            # Bring the VPN down first if it is currently active
            if nmcli -t -f NAME connection show --active | grep -qxF "WireGuard VPN"; then
                nmcli connection down id "WireGuard VPN"
            fi
            # Remove the NetworkManager connection (only if it exists)
            if nmcli -t -f NAME connection show | grep -qxF "WireGuard VPN"; then
                nmcli connection delete id "WireGuard VPN"
                echo -e "${white}[+] ${blue}NetworkManager connection removed${nocolor}"
            else
                echo -e "${white}[+] ${blue}No NetworkManager connection named 'WireGuard VPN' found${nocolor}"
            fi
            # Remove the toggle script
            rm -v "${app_home}/.local/bin/wireguard-vpn"
            rm -v "${app_home}/.local/share/applications/wireguard-vpn.desktop"
            rm -v "${app_home}/Desktop/wireguard-vpn.desktop"
            # Optionally remove the PATH line that the installer added to .bashrc
            path_line='export PATH="$HOME/.local/bin:$PATH"'
            if grep -qxF "${path_line}" "${app_home}/.bashrc" 2>/dev/null; then
                echo
                read -r -p 'Also remove the ~/.local/bin PATH entry from .bashrc? [y/N] ' input
                if [[ "${input}" == "y" || "${input}" == "Y" ]]; then
                    cp "${app_home}/.bashrc" "${app_home}/.bashrc.bak"
                    grep -vxF "${path_line}" "${app_home}/.bashrc.bak" > "${app_home}/.bashrc"
                    echo -e "${white}[+] ${blue}PATH entry removed (backup: ${app_home}/.bashrc.bak)${nocolor}"
                fi
            fi
        fi
    else
        echo
        read -p "Please provide wg0.conf in import folder of the script and press any key to continue ..."
        echo
        if [ -f ./import/wg0.conf ]; then
            nmcli connection import type wireguard file ./import/wg0.conf
            nmcli connection modify wg0 connection.id "WireGuard VPN"
            mkdir -p "${app_home}/.local/bin"
            cp -v ./assets/opt_wireguard-vpn.sh ${app_home}/.local/bin/wireguard-vpn
            cp -v ./assets/opt_wireguard-vpn.desktop ${app_home}/.local/share/applications
            cp -v ./assets/opt_wireguard-vpn.desktop ${app_home}/Desktop
            # Make sure ~/.local/bin is in PATH for interactive shells
            if ! grep -qs '\.local/bin' "${app_home}/.bashrc"; then
                echo 'export PATH="$HOME/.local/bin:$PATH"' >> "${app_home}/.bashrc"
                echo
                echo -e "${white}[+] ${blue}Added ~/.local/bin to PATH in ${app_home}/.bashrc${nocolor}"
            fi
        else
            echo
            echo -e "\n${red}[+] ${white}./import/wg0.conf not found! Start again.${nocolor}\n"
        fi
    fi
    echo
    read -p "Press any key to resume ..."
}

opt_fan-profile(){
    clear
    draw_logo
    echo -e "\n${white}[+] ${blue}Add show-fan-profile script in /usr/local/bin...${nocolor}\n"

    if [ -f /usr/local/bin/show-fan-profile ]; then
        read -p 'Show-fan-profile script already exists! Do you want to remove it? [y/N] ' input
        if [[ ${input} == "y" ]]; then
            sudo rm -v /usr/local/bin/show-fan-profile
        fi
    else
        sudo cp ./assets/opt_show-fan-profile.sh /usr/local/bin/show-fan-profile
    fi
    echo
    read -p "Press any key to resume ..."
}

opt_iptables(){
    clear
    draw_logo
    echo -e "\n${white}[+] ${blue}Add preconfigured iptables ruleset script to /etc/iptables...${nocolor}\n"

    if grep -qx "# Do not delete this file or edit this first comment! It is from arch-updater!" /etc/iptables/iptables.rules ; then
        read -p 'Iptables ruleset already exists! Do you want to remove it? [y/N] ' input
        if [[ ${input} == "y" ]]; then
            sudo systemctl disable --now iptables.service
            sudo rm -v /etc/iptables/iptables.rules
            sudo touch /etc/iptables/iptables.rules
            if pacman -Q iptables-nft &> /dev/null ; then
                read -p 'Do you also want iptables itself to be removed? [y/N] ' input
                if [[ ${input} == "y" ]]; then
                    sudo pacman -Rsnc iptables-nft
                fi
            fi
        fi
    else
        if ! pacman -Q iptables-nft &> /dev/null ; then
            sudo pacman -S iptables-nft
        fi
        sudo systemctl disable --now iptables.service
        read -p 'Do you want to edit iptables rulelist before installing? [y/N] ' input
        if [[ ${input} == "y" ]]; then
            nano ./assets/opt_iptables.rules
        fi
        sudo cp -v ./assets/opt_iptables.rules /etc/iptables/iptables.rules
        sudo systemctl enable --now iptables.service
    fi
    echo
    read -p "Press any key to resume ..."
}

opt_isomount(){
    clear
    draw_logo
    echo -e "\n${white}[+] ${blue}Add/Remove mount ISO option to right-click context menu in Dolphin.${nocolor}\n"
    cd ${SCRIPT_DIR}
    if [ -f "${app_home}/.local/bin/iso-mount" ]; then
        read -r -p 'Context menu entry already exists! Do you want to remove it? [y/N] ' input
        if [[ "${input}" == "y" ]]; then
            ./assets/opt_iso-mount.sh uninstall
        fi
    else
        ./assets/opt_iso-mount.sh install
    fi
    echo
    read -p "Press any key to resume ..."
}
