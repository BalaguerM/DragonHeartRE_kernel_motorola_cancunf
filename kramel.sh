#!/usr/bin/env bash
# Written by: cyberknight777
# YAKB v2.0
# Copyright (c) 2022-2023 Cyber Knight <cyberknight755@gmail.com>
#
#			GNU GENERAL PUBLIC LICENSE
#			 Version 3, 29 June 2007
#
# Copyright (C) 2007 Free Software Foundation, Inc. <https://fsf.org/>
# Everyone is permitted to copy and distribute verbatim copies
# of this license document, but changing it is not allowed.

# Some Placeholders: [!] [*] [✓] [✗]

export CONFIG=dragonheart_defconfig
export KDIR=$(pwd)
export DATE=$(date +"%Y-%m-%d")
export CODENAME="cancunf"
export re="rc"

export PROCS=$(nproc --all)

OUT_DIR="${KDIR}/out"
DIST_DIR="${OUT_DIR}/dist"
AK3="${KDIR}/anykernel3-dragonheart"

DLKM_DIR="${OUT_DIR}/vendor_dlkm"
VNDR_DIR="${OUT_DIR}/vendor_ramdisk"
DEPMOD_DIR="lib/modules/0.0"
DLKM_MODULES_DIR="vendor/lib/modules"
VNDR_MODULES_DIR="lib/modules"
DLKM_MODULES_DIR_FULL="${DLKM_DIR}/${DEPMOD_DIR}/${DLKM_MODULES_DIR}"
VNDR_MODULES_DIR_FULL="${VNDR_DIR}/${DEPMOD_DIR}/${VNDR_MODULES_DIR}"
DLKM_MODULES_LOAD="${DLKM_MODULES_DIR_FULL}/modules.load"
VNDR_MODULES_LOAD="${VNDR_MODULES_DIR_FULL}/modules.load"

VERSION=$(grep ver= version | cut -d= -f2)
zipn=DragonHeartRE-"${CODENAME}"-"${VERSION}"

VENDOR_DLKM_EXTRA=(
	bq25980_mmi.ko
	bt_drv_connac1x.ko
	connfem.ko
	fmradio_drv_mt6631_6635.ko
	fpsensor_mtk_spi.ko
	goodix_fps_tee.ko
	gps_drv_stp.ko
	gps_pwr.ko
	ilitek_v3_mmi.ko
	leds-gpio.ko
	mmi_decrete_charger_cp_qc3p.ko
	mmi_info.ko
	nova_0flash_mmi_v2.ko
	nxp_ese.ko
	nxp_i2c.ko
	qpnp_adaptive_charge.ko
	sec_nfc.ko
	sensors_class.ko
	sx937x_sar.ko
	utags.ko
	wlan_drv_gen4m_6855.ko
	wmt_chrdev_wifi.ko
	wmt_drv.ko
)

VENDOR_RAMDISK_EXTRA=(
	clk-dbg-mt6855.ko
	clk-disable-unused.ko
	clk-fmeter-mt6855.ko
	emi-mpu-hook-v1.ko
	ilitek_v3_mmi.ko
	mmi_info.ko
	mtk_battery_oc_throttling.ko
	mtk-cqdma.ko
	mtk_dynamic_loading_throttling.ko
	mtk_low_battery_throttling.ko
	mtk-mbox.ko
	mtk_mdpm.ko
	mtk_pbm.ko
	mtk-pm-domain-disable-unused.ko
	mtk_rpmsg_mbox.ko
	mtk_tinysys_ipi.ko
	nova_0flash_mmi_v2.ko
	reboot-mode.ko
	sec.ko
	sensors_class.ko
	spmi-mtk-mpu.ko
	syscon-reboot-mode.ko
	zram.ko
	zsmalloc.ko
)

MAKE+=(
	O="${OUT_DIR}"
	LLVM="${KDIR}"/clang/bin/
)
LINKER="${KDIR}/clang/bin/ld.lld"

clean() {
	rm -rf "${OUT_DIR}"
	rm -rf "${AK3}"/{*.zip,*.gz,config/vendor_dlkm*,dtb,dtbo.img,modules/dlkm.*}
}

rgn() {
	if [ ! -d "${DIST_DIR}" ]; then
		mkdir -p "${DIST_DIR}"
	fi
	make "${MAKE[@]}" "${CONFIG}"
	cp "${OUT_DIR}"/.config "${KDIR}"/arch/arm64/configs/"${CONFIG}"
}

mcfg() {
	rgn
	make "${MAKE[@]}" menuconfig
	cp "${OUT_DIR}"/.config "${KDIR}"/arch/arm64/configs/"${CONFIG}"
}

img() {
	rgn
	BUILD_START=$(date +"%s")
	make -j"$PROCS" "${MAKE[@]}"
	if [ -f "${OUT_DIR}/arch/arm64/boot/Image.gz" ]; then
		cp -p "${OUT_DIR}"/arch/arm64/boot/{Image.gz,dtbo.img,dts/mediatek/mt6855.dtb} "${DIST_DIR}"/
	fi
}

dtb() {
	rgn
	make -j"$PROCS" "${MAKE[@]}" mediatek/mt6855.dtb dtbo.img
	cp -p "${OUT_DIR}"/arch/arm64/boot/dts/mediatek/mt6855.dtb "${OUT_DIR}"/arch/arm64/boot/dtbo.img "${DIST_DIR}"/
}

_depmod() {
	rgn

	mkdir -p "${DLKM_MODULES_DIR_FULL}" "${VNDR_MODULES_DIR_FULL}"
	
	cat "${KDIR}"/modules.load.vendor_dlkm > "${DLKM_MODULES_LOAD}"
	cat "${KDIR}"/modules.load.vendor_boot > "${VNDR_MODULES_LOAD}"
	
	while IFS= read -r modname; do
		cp -p "${DIST_DIR}"/"${modname}" "${DLKM_MODULES_DIR_FULL}"/ 
	done <"${DLKM_MODULES_LOAD}"

	while IFS= read -r modname; do
		cp -p "${DIST_DIR}"/"${modname}" "${VNDR_MODULES_DIR_FULL}"/
	done <"${VNDR_MODULES_LOAD}"

	for mod in "${VENDOR_DLKM_EXTRA[@]}"; do
		cp -p "${DIST_DIR}"/"${mod}" "${DLKM_MODULES_DIR_FULL}"/
	done

	for mod in "${VENDOR_RAMDISK_EXTRA[@]}"; do
		cp -p "${DIST_DIR}"/"${mod}" "${VNDR_MODULES_DIR_FULL}"/
	done

	cat <<EOF >"${AK3}"/config/vendor_dlkm_fs_config
/ 0 0 0755
vendor_dlkm/ 0 0 0755
vendor_dlkm/lost+found 0 0 0755
vendor_dlkm/etc 0 0 0755
vendor_dlkm/etc/NOTICE.xml.gz 0 0 0644
vendor_dlkm/etc/build.prop 0 0 0644
vendor_dlkm/etc/fs_config_dirs 0 0 0644
vendor_dlkm/etc/fs_config_files 0 0 0644
vendor_dlkm/lib 0 0 0755
vendor_dlkm/lib/modules 0 0 0755
EOF

	cat <<EOF >"${AK3}"/config/vendor_dlkm_file_contexts
/ u:object_r:vendor_file:s0
/vendor_dlkm(/.*)? u:object_r:vendor_file:s0
/vendor_dlkm/etc(/.*)? u:object_r:vendor_configs_file:s0
EOF

	depmod -b "${DLKM_DIR}" 0.0
	cp -p "${DLKM_DIR}"/"${DEPMOD_DIR}"/modules.{alias,dep,softdep} "${DLKM_MODULES_DIR_FULL}"/

	for file in "${DLKM_MODULES_DIR_FULL}"/*; do
		echo "vendor_dlkm/lib/modules/$(basename "${file}") 0 0 0644" >> "${AK3}"/config/vendor_dlkm_fs_config
	done

	sed -i -e 's|\([^: ]*lib/modules/[^: ]*\)|/\1|g' "${DLKM_MODULES_DIR_FULL}"/modules.dep
	tar -cvpf - -C "${DLKM_DIR}/${DEPMOD_DIR}/vendor" lib/ | xz -9e -T0 >"${DIST_DIR}/dlkm.tar.xz"

	depmod -b "${VNDR_DIR}" 0.0
	cp -p "${VNDR_DIR}"/"${DEPMOD_DIR}"/modules.{alias,dep,softdep} "${VNDR_MODULES_DIR_FULL}"/
	sed -i -e 's|\([^: ]*lib/modules/[^: ]*\)|/\1|g' "${VNDR_MODULES_DIR_FULL}"/modules.dep
	find "${VNDR_DIR}"/"${DEPMOD_DIR}"/lib | sort | sed "s|^${VNDR_DIR}/${DEPMOD_DIR}/||" | (cd "${VNDR_DIR}"/"${DEPMOD_DIR}" && cpio -o -H newc) | lz4 -l -12 --favor-decSpeed >"${DIST_DIR}/dlkm.cpio.lz4"

	cat "${KDIR}"/modules.load.recovery > "${AK3}"/config/modules.load.recovery
}

mod() {
	rgn
	make -j"$PROCS" "${MAKE[@]}" modules
	make "${MAKE[@]}" INSTALL_MOD_PATH="${OUT_DIR}"/modules modules_install

	MOD=$(find "${OUT_DIR}"/modules -type f -name "*.ko")
	for FILE in ${MOD}; do
		cp -p "${FILE}" "${DIST_DIR}"/
		FILENAME=$(basename "${FILE}")
		OBJCOPY="${KDIR}"/clang/bin/llvm-objcopy
		"${OBJCOPY}" --strip-debug "${DIST_DIR}"/"${FILENAME}"
	done

	_depmod
}

hdr() {
	rgn
	make -j"$PROCS" "${MAKE[@]}" INSTALL_HDR_PATH="${OUT_DIR}"/kernel_uapi_headers/usr headers_install
	find "${OUT_DIR}"/kernel_uapi_headers '(' -name ..install.cmd -o -name .install ')' -exec rm '{}' +
	tar -czf "${OUT_DIR}"/kernel-uapi-headers.tar.gz --directory="${OUT_DIR}"/kernel_uapi_headers usr/
	cp -p "${OUT_DIR}"/kernel-uapi-headers.tar.gz "${DIST_DIR}"/
}

lto() {
	if [[ ${1} == "full" ]]; then
		"${KDIR}"/scripts/config --file "${KDIR}"/arch/arm64/configs/"${CONFIG}" -e LTO_CLANG_FULL -d LTO_CLANG_THIN
	else [[ ${1} == "thin" ]]; then
		"${KDIR}"/scripts/config --file "${KDIR}"/arch/arm64/configs/"${CONFIG}" -d LTO_CLANG_FULL -e LTO_CLANG_THIN
	fi
}

mkzip() {
	cat "${DIST_DIR}"/mt6855.dtb >"${AK3}"/dtb
	cp "${DIST_DIR}"/dtbo.img "${AK3}"/dtbo.img
	cp -p "${DIST_DIR}"/Image.gz "${AK3}"/
	cp -p "${DIST_DIR}"/dlkm.cpio.lz4 "${AK3}"/modules/
	cp -p "${DIST_DIR}"/dlkm.tar.xz "${AK3}"/modules/
	cd "${AK3}"
	zip -r9 "$zipn".zip . -x ".git*" -x "*.zip"
}

obj() {
	rgn
	make -j"$PROCS" "${MAKE[@]}" "${1}"
}

extmod() {
	rgn
	make -j"$PROCS" "${MAKE[@]}" modules_prepare
	make -j"$PROCS" "${MAKE[@]}" M="${1}" modules
}

upr() {
	"${KDIR}"/scripts/config --file "${KDIR}"/arch/arm64/configs/"${CONFIG}" --set-str CONFIG_LOCALVERSION "-DragonHeartRE-${1}"
	rgn
}

helpmenu() {
	echo -e "\n\e[1m
usage: bash $0 <arg>

example: bash $0 mcfg
example: bash $0 mcfg img
example: bash $0 mcfg img mkzip
example: bash $0 --obj=drivers/android/binder.o
example: bash $0 --obj=kernel/sched/
example: bash $0 --extmod=private/google-modules/amplifiers/cs35l41
example: bash $0 --upr=r16
example: bash $0 --pre=YAAP/device_xiaomi_sunny-kernel
example: bash $0 --lto=thin

	 mcfg   Runs make menuconfig
	 img    Builds Kernel
	 dtb    Builds dtb(o).img
	 mod    Builds out-of-tree modules
	 hdr    Builds kernel UAPI headers
	 --lto  Modify LTO mode
	 mkzip  Builds anykernel3 zip
	 --obj  Builds specific driver/subsystem
	 --extmod Builds external modules
	 rgn    Regenerates defconfig
	 --upr  Uprevs kernel version in defconfig
\e[0m"
}

# A function to setup menu-based usage.
ndialog() {
	HEIGHT=26
	WIDTH=40
	CHOICE_HEIGHT=20
	BACKTITLE="Yet Another Kernel Builder"
	TITLE="YAKB v2.0"
	MENU="Choose one of the following options: "
	OPTIONS=(1 "Build kernel"
		2 "Build DTBs"
		3 "Build modules"
		4 "Build UAPI kernel headers"
		6 "Modify LTO mode"
		7 "Open menuconfig"
		8 "Regenerate defconfig"
		9 "Uprev localversion"
		10 "Build AnyKernel3 zip"
		11 "Build a specific object"
		12 "Build an external module"
		13 "Clean"
		14 "Exit"
	)
	CHOICE=$(dialog --clear \
		--backtitle "${BACKTITLE}" \
		--title "${TITLE}" \
		--menu "${MENU}" \
		"${HEIGHT}" "${WIDTH}" "${CHOICE_HEIGHT}" \
		"${OPTIONS[@]}" \
		2>&1 >/dev/tty)
	clear
	case "${CHOICE}" in
	1)
		img
		echo -ne "\e[1mPress enter to continue or 0 to exit! \e[0m"
		read -r a1
		if [ "${a1}" == "0" ]; then
			exit 0
		else
			ndialog
		fi
		;;
	2)
		dtb
		echo -ne "\e[1mPress enter to continue or 0 to exit! \e[0m"
		read -r a1
		if [ "${a1}" == "0" ]; then
			exit 0
		else
			ndialog
		fi
		;;
	3)
		mod
		echo -ne "\e[1mPress enter to continue or 0 to exit! \e[0m"
		read -r a1
		if [ "${a1}" == "0" ]; then
			exit 0
		else
			ndialog
		fi
		;;
	4)
		hdr
		echo -ne "\e[1mPress enter to continue or 0 to exit! \e[0m"
		read -r a1
		if [ "${a1}" == "0" ]; then
			exit 0
		else
			clear
			ndialog
		fi
		;;
	6)
		dialog --inputbox --stdout "Enter LTO mode (thin|full): " 15 50 | tee .l
		lt=$(cat .l)
		if [ -z "${lt}" ]; then
			rm .l
			abort "No input detected!"
		fi
		lto "${lt}"
		rm .l
		echo -ne "\e[1mPress enter to continue or 0 to exit! \e[0m"
		read -r a1
		if [ "${a1}" == "0" ]; then
			exit 0
		else
			ndialog
		fi
		;;
	7)
		mcfg
		echo -ne "\e[1mPress enter to continue or 0 to exit! \e[0m"
		read -r a1
		if [ "${a1}" == "0" ]; then
			exit 0
		else
			ndialog
		fi
		;;
	8)
		rgn
		echo -ne "\e[1mPress enter to continue or 0 to exit! \e[0m"
		read -r a1
		if [ "${a1}" == "0" ]; then
			exit 0
		else
			ndialog
		fi
		;;
	9)
		dialog --inputbox --stdout "Enter version number: " 15 50 | tee .t
		ver=$(cat .t)
		if [ -z "${ver}" ]; then
			rm .t
			abort "No input detected!"
		fi
		upr "${ver}"
		rm .t
		echo -ne "\e[1mPress enter to continue or 0 to exit! \e[0m"
		read -r a1
		if [ "${a1}" == "0" ]; then
			exit 0
		else
			ndialog
		fi
		;;
	10)
		mkzip
		echo -ne "\e[1mPress enter to continue or 0 to exit! \e[0m"
		read -r a1
		if [ "${a1}" == "0" ]; then
			exit 0
		else
			ndialog
		fi
		;;
	11)
		dialog --inputbox --stdout "Enter object path: " 15 50 | tee .f
		ob=$(cat .f)
		if [ -z "${ob}" ]; then
			rm .f
			abort "No input detected!"
		fi
		obj "${ob}"
		rm .f
		echo -ne "\e[1mPress enter to continue or 0 to exit! \e[0m"
		read -r a1
		if [ "${a1}" == "0" ]; then
			exit 0
		else
			ndialog
		fi
		;;
	12)
		dialog --inputbox --stdout "Enter object path: " 15 50 | tee .e
		ex=$(cat .e)
		if [ -z "${ex}" ]; then
			rm .e
			abort "No input detected!"
		fi
		extmod "${ex}"
		rm .e
		echo -ne "\e[1mPress enter to continue or 0 to exit! \e[0m"
		read -r a1
		if [ "${a1}" == "0" ]; then
			exit 0
		else
			ndialog
		fi
		;;
	13)
		clean
		img
		echo -ne "\e[1mPress enter to continue or 0 to exit! \e[0m"
		read -r a1
		if [ "${a1}" == "0" ]; then
			exit 0
		else
			clear
			ndialog
		fi
		;;
	14)
		echo -e "\n\e[1m Exiting YAKB...\e[0m"
		sleep 3
		exit 0
		;;
	esac
}

if [ "${CI}" == 1 ]; then
	upr "${VERSION}"
fi

if [[ -z $* ]]; then
	ndialog
fi

for arg in "$@"; do
	case "${arg}" in
	"mcfg")
		mcfg
		;;
	"img")
		img
		;;
	"dtb")
		dtb
		;;
	"mod")
		mod
		;;
	"hdr")
		hdr
		;;
	"--lto="*)
		ltom="${arg#*=}"
		if [[ -z ${ltom} ]]; then
			echo "Use --lto=(thin|full)"
			exit 1
		else
			lto "${ltom}"
		fi
		;;
	"mkzip")
		mkzip
		;;
	"--obj="*)
		object="${arg#*=}"
		if [[ -z ${object} ]]; then
			echo "Use --obj=filename.o"
			exit 1
		else
			obj "${object}"
		fi
		;;
	"--extmod="*)
		module="${arg#*=}"
		if [[ -z ${module} ]]; then
			echo "Use --extmod=/path/to/modulesource"
			exit 1
		else
			extmod "${module}"
		fi
		;;
	"rgn")
		rgn
		;;
	"--upr="*)
		vers="${arg#*=}"
		if [[ -z ${vers} ]]; then
			echo "Use --upr=version"
			exit 1
		else
			upr "${vers}"
		fi
		;;
	"clean")
		clean
		;;
	"help")
		helpmenu
		exit 1
		;;
	*)
		helpmenu
		exit 1
		;;
	esac
done
