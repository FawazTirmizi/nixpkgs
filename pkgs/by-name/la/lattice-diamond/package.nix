{
  lib,
  stdenv,
  unzip,
  autoPatchelfHook,
  makeWrapper,
  file,
  requireFile,
  glib,
  zlib,
  freetype,
  fontconfig,
  xorg,
  libusb-compat-0_1,
  coreutils,
}:

stdenv.mkDerivation {
  pname = "diamond";
  version = "3.14";

  nativeBuildInputs = [
    unzip
    autoPatchelfHook
    makeWrapper
    file
    # Runtime dependencies for autoPatchElf
    freetype
    fontconfig
    xorg.libSM
    xorg.libICE
    xorg.libxcb
    xorg.libXrandr
    xorg.libXrender
    xorg.libXext
    xorg.libX11
    xorg.libXt
    xorg.libXtst
    xorg.libXft
    xorg.libXxf86vm
    xorg.libXScrnSaver
  ];

  src = requireFile {
    name = "3.14.0.75.2_Diamond_lin.zip";
    url = "https://www.latticesemi.com/view_document?document_id=54455";
    sha256 = "8e793407c595455af5304b68fdc7c16d7992a5f1ed0fb963998db88699292a95";
  };

  buildCommand = ''
    prefix=diamond

    echo "Unpacking $src..."
    unzip $src

    runfile=$(pwd)/3.14.0.75.2_Diamond_lin.run

    mkdir -p $out/$prefix

    cd $out

    autoPatchelf $runfile

    $runfile --console --prefix=$out/$prefix

    # Patch shebangs in start scripts .
    cd $out/$prefix/bin/lin64
    for tool in \
        programmer \
        pgrcmd \
        diamond_env \
        powercal \
        model300 \
        update \
        diamond \
        debugger \
        ddtcmd \
        cableserver \
        revealrva \
        ipexpress \
        fileutility \
        diamond ; do

        echo "Patching script $prefix/bin/lin64/$tool..."
        patchShebangs $tool
    done

    addAutoPatchelfSearchPath $libPath $out/$prefix/bin/lin64 $out/$prefix/ispfpga/bin/lin64 $out/$prefix/tcltk/lib
    autoPatchelf $out/$prefix

    # Patch absolute /usr/bin/id path in script
    sed -i -e "s#/usr/bin/id#${coreutils}/bin/id#" $out/$prefix/synpbase/bin/config/platform_set

    # Remove 32-bit libz.
    rm $out/$prefix/bin/lin64/libz.{so,so.1}

    # Make wrappers. The purpose of these is just to call the target program
    # using its absolute path - otherwise, it will crash.
    mkdir -p bin
    for tool in diamond pnmainc ddtcmd ; do
        makeWrapper $out/$prefix/bin/lin64/$tool $out/bin/$tool
    done
  '';

  libPath = lib.makeLibraryPath [
    glib
    zlib
    freetype
    fontconfig
    xorg.libSM
    xorg.libICE
    xorg.libXrandr
    xorg.libXrender
    xorg.libXext
    xorg.libX11
    xorg.libXft
    xorg.libXxf86vm
    xorg.libXt
    xorg.libXtst
    xorg.libXScrnSaver
    libusb-compat-0_1
  ];

  meta = {
    description = "Vendor development tools for Lattice FPGA devices";
    longDescription = ''
      Lattice Diamond software is the leading-edge software design environment
      for cost- sensitive, low-power Lattice FPGA architectures. It is the
      next-generation replacement for ispLEVER.
    '';
    homepage = "https://www.latticesemi.com/latticediamond";
    license = lib.licenses.unfree;
    maintainers = with lib.maintainers; [ q3k ];
    platforms = [ "x86_64-linux" ];
  };
}
