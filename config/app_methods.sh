#!/usr/bin/env bash

### config read/write function
## Very nice, credits: https://unix.stackexchange.com/a/433816

sed_escape() {
  sed -e 's/[]\/$*.^[]/\\&/g'
}

cfg_write() { # path, key, value
  cfg_delete "$1" "$2"
  echo "$2=$3" >> "$1"
}

cfg_read() { # path, key -> value
  test -f "$1" && grep "^$(echo "$2" | sed_escape)=" "$1" | sed "s/^$(echo "$2" | sed_escape)=//" | tail -1
}

cfg_delete() { # path, key
  test -f "$1" && sed -i "/^$(echo $2 | sed_escape).*$/d" "$1"
}

cfg_haskey() { # path, key
  test -f "$1" && grep "^$(echo "$2" | sed_escape)=" "$1" > /dev/null
}

# reflector settings
if [ -f ~/.config/arch_updater.conf ]; then
    country=$(cfg_read ~/.config/arch_updater.conf country)
    age=$(cfg_read ~/.config/arch_updater.conf age)
    protocol=$(cfg_read ~/.config/arch_updater.conf protocol)
    latest=$(cfg_read ~/.config/arch_updater.conf latest)
fi

set_reflector(){
    clear
    draw_logo
    echo -e "\n${white}[+] ${blue}reflector settings...${nocolor}\n"
	echo "     Country = $country"
	echo "     Age = $age"
	echo "     Protocol = $protocol"
	echo "     Latest = $latest"
	echo ""
	read -p "Do you want to change settings? [y/N] " input
	if [[ ${input} == 'y' ]]; then
        echo -e "\n${white}[+] ${blue}Enter a valid country or country code or nothing for all available mirrors.${nocolor}"
        echo -e "${white} ${blue}A list of countries separated by commas is possible, e.g. like France,sweden,de,CZ .${nocolor}"
        echo -e "${white}   ${blue}Press [l] for a list of available countries...${nocolor}\n"
        read -p "Country: " input
        until [ ! "${input}" = "l" ] ;
        do
            reflector --list-countries
            read -p "Country: " input
        done
        country=${input}
        cfg_write ~/.config/arch_updater.conf country ${input}
        echo -e "\n${white}[+] ${blue}Enter the max age in hours the mirrors should have.${nocolor}"
        echo -e "${white}   ${blue}Or enter nothing to choose all alvailable.${nocolor}\n"
        read -p "n hours of last mirror update: " input
        age=${input}
        cfg_write ~/.config/arch_updater.conf age ${input}
        echo -e "\n${white}[+] ${blue}Enter the allowed protocol(s), like http or https${nocolor}"
        echo -e "${white}   ${blue}Or enter nothing to choose all alvailable.${nocolor}\n"
        read -p "Protocol: " input
        protocol=${input}
        cfg_write ~/.config/arch_updater.conf protocol ${input}
        echo -e "\n${white}[+] ${blue}Limit the list to the latest n servers.${nocolor}"
        echo -e "${white}   ${blue}Or enter nothing to choose all alvailable.${nocolor}\n"
        read -p "n amount of latest mirrors: " input
        latest=${input}
        cfg_write ~/.config/arch_updater.conf latest ${input}
        echo
        read -p "Would you like to update the mirrorlist right now? [y/N]: " input
        if [[ ${input} = "y" ]]; then
            update_mirrorlist
        fi
    fi
}

### install yay AUR helper
install_yay(){
    if ! command -v yay &> /dev/null ; then
        echo -e "\n${white}[+] ${blue}Yay is not installed, installing...${nocolor}\n"
        if [ "$(pacman -Qe chaotic-keyring 2> /dev/null | wc -l)" -ge 1 ] ; then
            sudo pacman -S yay
        else
            sudo pacman -S fakeroot debugedit git
            git clone https://aur.archlinux.org/yay.git
            cd yay
            makepkg -si
            cd ..
            rm -rf yay
        fi
        echo -e "\n${white}[+] ${blue}Yay should be installed. Please run operation again...${nocolor}\n"
    fi
}

update_arch(){
    clear
    draw_logo
    echo -e "\n${white}[+] ${blue}Updating ${system_os}... ${nocolor}\n"

    echo -e "${white}[+] ${blue}...standard packages using pacman ${nocolor}\n"
    sudo pacman -Syu

	if [[ ${app_yay} == "1" ]]; then
        echo -e "${white}[+] ${blue}...AUR packages using yay ${nocolor}\n"
        yay -Syu
    fi
    if [[ ${app_flatpak} == "1" ]]; then
        echo -e "\n${white}[+] ${blue}...updating flatpaks ${nocolor}\n"
        flatpak update
    fi
    echo
    read -p "Press any key to resume ..."
}

update_mirrorlist(){
	clear
	draw_logo
	echo -e "\n${white}[+] ${blue}Updating ${system_os} mirrorlist with reflector... ${nocolor}\n"

	if ! command -v reflector &> /dev/null ; then
        sudo pacman -S reflector rsync
        sudo systemctl enable reflector.timer --now
    fi
    if [ -f /etc/xdg/reflector/reflector.conf ]; then
        sudo rm /etc/xdg/reflector/reflector.conf
    fi
    echo "--country ${country}" | sudo tee -a /etc/xdg/reflector/reflector.conf > /dev/null
    echo "--age ${age}" | sudo tee -a /etc/xdg/reflector/reflector.conf > /dev/null
    echo "--protocol ${protocol}" | sudo tee -a /etc/xdg/reflector/reflector.conf > /dev/null
    echo "--latest ${latest}" | sudo tee -a /etc/xdg/reflector/reflector.conf > /dev/null
    echo "--sort rate" | sudo tee -a /etc/xdg/reflector/reflector.conf > /dev/null
    echo "--ipv4" | sudo tee -a /etc/xdg/reflector/reflector.conf > /dev/null
    echo "--save ${PACMAN_DIR}/mirrorlist" | sudo tee -a /etc/xdg/reflector/reflector.conf > /dev/null
    sudo reflector -c ${country} -a ${age} -p ${protocol} -l ${latest} --sort rate --ipv4 --verbose --save ${PACMAN_DIR}/mirrorlist
    sudo pacman -S archlinux-keyring
    if [ "$(pacman -Qe chaotic-keyring 2> /dev/null | wc -l)" -ge 1 ] ; then
        sudo pacman -S chaotic-keyring
    fi
    echo
    read -p "Press any key to resume ..."
}

clean_arch(){
    clear
    draw_logo
	echo -e "\n${white}[+] ${blue}Cleaning ${system_os}...${nocolor}\n"
    cache_size=$(du -sh ~/.cache)
    paccache_size=$(du -sh /var/cache/pacman/pkg)

	echo -e "${cyan} Size of current user's cache: ${nocolor}  ${cache_size}\n"
	echo -e "${cyan} Size of pacman cache:         ${nocolor}  ${paccache_size}\n"
    echo
	if command -v yay &> /dev/null ; then
		echo
        read -p 'Do you want to clear all (y) cached packages or just the ones that are not installed (N)? [y/N] ' input
		if [[ ${input} == "y" ]]; then
			if [[ ${app_yay} == "1" ]]; then
                yay -Scc
            else
                sudo pacman -Scc
            fi
		else
            if [[ ${app_yay} == "1" ]]; then
                yay -Sc
            else
                sudo pacman -Sc
            fi
		fi
		unused=$(pacman -Qtdq)
		if [ "$(echo ${unused} | wc -l)" -gt 1 ]; then
            echo -e "\n${cyan} This is a list of packages not used by anyone... ${nocolor}\n"
            echo -e "${red}${unused}${nocolor}\n"
            read -p 'Do you want to remove these packages? [y/N] ' input
            if [[ ${input} == "y" ]]; then
                sudo pacman -Rnsc $(yay -Qtdq)
            fi
        fi
	fi
	echo
    read -p 'Do you want to delete the contents of ~/.cache directory? [y/N] ' input
    if [[ ${input} == "y" ]]; then
		rm -rfv ~/.cache/*
	else
        read -p 'Do you want to delete the contents of ~/.cache/yay directory? [y/N] ' input
        if [[ ${input} == "y" ]]; then
            rm -rfv ~/.cache/yay/*
        fi
	fi
	if [[ ${app_flatpak} == "1" ]]; then
        echo
		read -p 'Do you want to remove unused flatpak packages ? [y/N] ' input
        if [[ ${input} == "y" ]]; then
            flatpak uninstall --unused
        fi
    fi
	clear
	draw_logo
	cache_size=$(du -sh ~/.cache)
    paccache_size=$(du -sh /var/cache/pacman/pkg)
    echo
    echo -e "${cyan} Size of current user's cache: ${nocolor}  ${cache_size}\n"
    echo -e "${cyan} Size of pacman cache:         ${nocolor}  ${paccache_size}\n"
    echo
    read -p "Press any key to resume ..."
    unset paccache_size cache_size unused input
}

show_inst_pkg_official() {
    clear
    draw_logo

    local pkglist
    pkglist=$(comm -23 <(pacman -Qeq | sort -u) <(xargs -n 1 pactree -u <<< "${@}" | sort -u))

    if [ -z "$pkglist" ]; then
        echo "No suitable Packets found."
        return
    fi

    printf "%-15s %-35s %s\n" "Size (MB)" "Packet" "Description"
    printf '%s\n' "--------------------------------------------------------------------------------"

    LC_ALL=C pacman -Qi $pkglist | awk -v RS="" -F"\n" '
    {
        name=""; desc=""; size="";
        for (i=1; i<=NF; i++) {
            if ($i ~ /^Name/)            { split($i, a, ": "); name=a[2] }
            if ($i ~ /^Description/)     { split($i, a, ": "); desc=a[2] }
            if ($i ~ /^Installed Size/)  { split($i, a, ": "); size=a[2] }
        }
        split(size, s, " ")
        num=s[1]; unit=s[2]
        if (unit == "KiB")      mb = num/1024
        else if (unit == "MiB") mb = num
        else if (unit == "GiB") mb = num*1024
        else                    mb = 0
        printf "%.2f\t%s\t%s\n", mb, name, desc
    }' | sort -t$'\t' -k1 -n | while IFS=$'\t' read -r size name desc; do
        printf "%-15s %-35s %s\n" "$size" "$name" "$desc"
    done
    echo
    read -p "Press any key to resume ..."
}

show_inst_pkg_aur(){
    clear
    draw_logo
    local pkglist
    pkglist=$(comm -23 <(pacman -Qmq | sort -u) <(xargs -n 1 pactree -u <<< "${@}" | sort -u))

    if [ -z "$pkglist" ]; then
        echo "No suitable AUR-Packets found."
        return
    fi

    printf "%-15s %-35s %s\n" "Size (MB)" "Packet" "Description"
    printf '%s\n' "--------------------------------------------------------------------------------"

    LC_ALL=C pacman -Qi $pkglist | awk -v RS="" -F"\n" '
    {
        name=""; desc=""; size="";
        for (i=1; i<=NF; i++) {
            if ($i ~ /^Name/)            { split($i, a, ": "); name=a[2] }
            if ($i ~ /^Description/)     { split($i, a, ": "); desc=a[2] }
            if ($i ~ /^Installed Size/)  { split($i, a, ": "); size=a[2] }
        }
        split(size, s, " ")
        num=s[1]; unit=s[2]
        if (unit == "KiB")      mb = num/1024
        else if (unit == "MiB") mb = num
        else if (unit == "GiB") mb = num*1024
        else                    mb = 0
        printf "%.2f\t%s\t%s\n", mb, name, desc
    }' | sort -t$'\t' -k1 -n | while IFS=$'\t' read -r size name desc; do
        printf "%-15s %-35s %s\n" "$size" "$name" "$desc"
    done
    echo
    read -p "Press any key to resume ..."
}

show_inst_pkg_flatpak() {
    clear
    draw_logo

    if ! command -v flatpak >/dev/null 2>&1; then
        echo "Flatpak is not installed."
        read -n 1 -s -r -p "Press any key to resume ..."
        return 1
    fi

    local pkglist
    # All arguments are application IDs to exclude from the list
    pkglist=$(LC_ALL=C.UTF-8 flatpak list --app --columns=application,size,description |
        awk -F'\t' -v skip="$*" '
        BEGIN {
            n = split(skip, s, /[[:space:]]+/)
            for (i = 1; i <= n; i++) exclude[s[i]] = 1
        }
        $1 != "" && !($1 in exclude) {
            # Split size into number and unit (flatpak uses a non-breaking space)
            num = $2 + 0
            unit = $2
            gsub(/[^A-Za-z]/, "", unit)

            # Flatpak reports decimal units, convert to MiB like the pacman version
            if (unit == "kB")      bytes = num * 1000
            else if (unit == "MB") bytes = num * 1000 * 1000
            else if (unit == "GB") bytes = num * 1000 * 1000 * 1000
            else if (unit == "TB") bytes = num * 1000 * 1000 * 1000 * 1000
            else                   bytes = num

            printf "%.2f\t%s\t%s\n", bytes / 1048576, $1, $3
        }' | sort -t$'\t' -k1,1n)

    if [ -z "$pkglist" ]; then
        echo "No suitable Packets found."
        read -n 1 -s -r -p "Press any key to resume ..."
        return
    fi

    printf "%-15s %-45s %s\n" "Size (MB)" "Packet" "Description"
    printf '%s\n' "------------------------------------------------------------------------------------------"

    while IFS=$'\t' read -r size name desc; do
        printf "%-15s %-45s %s\n" "$size" "$name" "$desc"
    done <<< "$pkglist"

    echo
    read -n 1 -s -r -p "Press any key to resume ..."
}

show_env_vars(){
    clear
    draw_logo
    echo -e "${white}"
    cat << EOF
========================================================================

  [ System ]

  System OS       = ${system_os}
  Desktop         = ${de,,}
  Shell           = $SHELL (if it's false, reboot)
  User home       = ${app_home}

  [ Script ]

  Script path     = ${SCRIPT_DIR}

========================================================================
EOF
    echo -e "${nocolor}"
    read -p "Press any key to resume ..."
}

install_update_checker(){
    clear
    draw_logo
    echo -e "\n${white}[+] ${blue}Installing / Removing systemd updates checker...${nocolor}\n"

    local src_dir="./assets"
    local unit_dir="$HOME/.config/systemd/user"
    local bin_dir="$HOME/.local/bin"
    local service="update-check.service"
    local timer="update-check.timer"
    local script="update-check.sh"

    local installed=0
    local active=0

    [[ -f "$unit_dir/$service" || -f "$unit_dir/$timer" || -f "$bin_dir/$script" ]] && installed=1
    systemctl --user is-active --quiet "$timer" 2>/dev/null && active=1

    if (( installed || active )); then
        if (( active )); then
            echo -e "\n${white}[+] ${blue}update-check is already installed (timer active).${nocolor}"
        else
            echo -e "\n${white}[+] ${blue}update-check is already installed (timer not active).${nocolor}"
        fi
        echo "  [r] Remove"
        echo "  [n] Reinstall (overwrites files)"
        echo "  [a] Abort"
        read -p "Choice [r/n/a]: " choice

        case "$choice" in
            r|R)
                systemctl --user disable --now "$timer" 2>/dev/null
                systemctl --user stop "$service" 2>/dev/null
                rm -f "$unit_dir/$service" "$unit_dir/$timer" "$bin_dir/$script"
                systemctl --user daemon-reload
                echo -e "\n${white}[+] ${blue}update-check removed.${nocolor}"
                return 0
                ;;
            n|N)
                echo -e "\n${white}[+] ${blue}Installing again...${nocolor}"
                ;;
            *)
                echo "Abort."
                return 1
                ;;
        esac
    fi

    if [[ ! -f "$src_dir/$script" || ! -f "$src_dir/$service" || ! -f "$src_dir/$timer" ]]; then
        echo "Error: $script / $service / $timer not found in $src_dir ." >&2
        return 1
    fi

    mkdir -p "$unit_dir" "$bin_dir"
    cp "$src_dir/$script" "$bin_dir/$script"
    chmod +x "$bin_dir/$script"
    cp "$src_dir/$service" "$unit_dir/$service"
    cp "$src_dir/$timer" "$unit_dir/$timer"
    if ! command -v checkupdates >/dev/null 2>&1; then
        sudo pacman -S pacman-contrib
    fi
    systemctl --user daemon-reload
    systemctl --user enable --now "$timer"
    echo
    echo -e "\n${white}[+] ${blue}update-check installed and timer started.${nocolor}"
    echo
    systemctl --user status "$timer" --no-pager

    read -p "Press any key to resume ..."
}
