
enable_image_metadata_check() {
	case "$(board_name)" in
	asus,pe100a|\
	gateworks,imx8m*|\
	gw,imx8m*|\
	kontron,imx8mp-bl-osm-s|\
	olimex,imx8mp-som-evb)
		REQUIRE_IMAGE_METADATA=1
		;;
	esac
}
enable_image_metadata_check

# ASUS PE100A: the stock U-Boot (flash.bin at 33 KiB) and its environment
# (at 4 MiB) may live in the user area of the boot media. Never touch
# 32 KiB..16 MiB: write the partitions (from PARTITION_OFFSET=16M) first,
# then the partition table.
pe100a_write_image() {
	local dev="$1"
	shift

	v "Writing partitions to $dev (keeping 32KiB-16MiB bootloader area)..."
	get_image "$@" | tail -c +16777217 | \
		dd of="$dev" bs=1M seek=16 conv=fsync || return 1
	v "Writing partition table to $dev..."
	get_image "$@" | \
		dd of="$dev" bs=32k count=1 iflag=fullblock conv=fsync || return 1
	sync
}

platform_check_image() {
	local board=$(board_name)

	case "$board" in
	asus,pe100a|\
	gateworks,imx8m*|\
	gw,imx8m*|\
	kontron,imx8mp-bl-osm-s|\
	olimex,imx8mp-som-evb)
		return 0
		;;
	esac

	echo "Sysupgrade is not yet supported on $board."
	return 1
}

platform_do_upgrade() {
	local board=$(board_name)

	case "$board" in
	asus,pe100a)
		export_bootdevice && export_partdevice diskdev 0 || {
			echo "Unable to find root device."
			return 1
		}
		pe100a_write_image "/dev/$diskdev" "$@"
		;;
	gateworks,imx8m*|\
	gw,imx8m*|\
	kontron,imx8mp-bl-osm-s|\
	olimex,imx8mp-som-evb)
		export_bootdevice && export_partdevice diskdev 0 || {
			echo "Unable to find root device."
			return 1
		}
		v "Updating /dev/$diskdev..."
		get_image "$@" | dd of="/dev/$diskdev" bs=4096 conv=fsync
		;;
	esac
}

platform_copy_config() {
	local board=$(board_name)
	local partdev

	case "$board" in
	asus,pe100a|\
	gateworks,imx8m*|\
	gw,imx8m*|\
	kontron,imx8mp-bl-osm-s|\
	olimex,imx8mp-som-evb)
		export_partdevice partdev 1 && {
			v "Storing $UPGRADE_BACKUP on /dev/$partdev..."
			mount -o rw,noatime "/dev/$partdev" /mnt
			cp -af "$UPGRADE_BACKUP" "/mnt/$BACKUP_FILE"
			umount /mnt
		}
		;;
	esac
}
