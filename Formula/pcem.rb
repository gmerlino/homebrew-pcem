class Pcem < Formula

  desc "PCem, a PC emulator "
  homepage "http://pcem-emulator.co.uk"
  license "GPL-2.0"
  head "https://github.com/sarah-walker-pcem/pcem.git", branch: "dev"

  depends_on "cmake" => :build
  depends_on "freetype" => :build
  depends_on "libslirp" => :build
  depends_on "ninja" => :build
  depends_on "openal-soft" => :build
  depends_on "pkg-config" => :build
  depends_on "sdl2-compat"
  depends_on "wxwidgets" => :build
#  depends_on "qt@5" => :build

  def install
#    args = %W[
#      -GNinja
#    args = %W[
#      -GXcode
#      -DCMAKE_BUILD_TYPE=Release
#      -DCMAKE_OSX_ARCHITECTURES="arm64"
#    ENV.append_path "PKG_CONFIG_PATH", Formula["sdl2"].opt_lib/"pkgconfig"
    ENV.append_path "CMAKE_PREFIX_PATH", Formula["sdl2-compat"].opt_include
#    ENV.append_path "CMAKE_PREFIX_PATH", Formula["wxwidgets"].opt_prefix
##    ENV.append_path "CMAKE_PREFIX_PATH", "#{HOMEBREW_PREFIX}/include"
#      -DCMAKE_BUILD_TYPE=Release
    args = %W[
      -GNinja
      -DCMAKE_BUILD_TYPE=Release
      -DCMAKE_OSX_ARCHITECTURES=arm64
      -DCMAKE_EXE_LINKER_FLAGS=-Wl,-rpath,@executable_path/../lib
      -DPCEM_DISPLAY_ENGINE=wxWidgets
      -DUSE_CDROM=ON
      -DUSE_NETWORKING=ON
      -DUSE_PCAP_NETWORKING=ON
      -DPLUGIN_ENGINE=ON
      -DUSE_EXPERIMENTAL=ON
      -DUSE_EXPERIMENTAL_PGC=ON
    ]
#      -DUSE_EXPERIMENTAL_PRINTER=ON
#    ]
    if OS.mac?
      args << "-DOPENGL_gl_LIBRARY=#{MacOS.sdk_path}/System/Library/Frameworks/OpenGL.framework"
#      args << "APPEND_LINKFLAGS=-headerpad_max_install_names"
      xcconfig = buildpath/"Overrides.xcconfig"
#      xcconfig.write <<~EOS
#        OTHER_LDFLAGS = #{xcconfig_original_ld_flags} -Wl,-headerpad_max_install_names
      xcconfig.write <<~EOS
        OTHER_LDFLAGS = $(inherited) -Wl,-headerpad_max_install_names \
          -Wl,-rpath,@executable_path/../lib
        VALID_ARCHS=#{Hardware::CPU.arch}
      EOS
      ENV["XCODE_XCCONFIG_FILE"] = xcconfig
      ENV.append "CFLAGS", "-Dfseeko64=fseeko -Dftello64=ftello"
    end
    mkdir "build" do
      system "cmake", "..", *std_cmake_args, *args
      system "ninja"
      system "ninja", "install"
#      system "xcodebuild", "-configuration", "Release"
    end
    if OS.mac?
      pkgshare.install "cmake/macos/PCem.entitlements"
      prefix.install bin/"PCem.app"
      bin.install_symlink prefix/"PCem.app/Contents/MacOS/PCem" => "pcem"
    end
  end

  on_macos do
    post_install_steps do
      run "/usr/bin/codesign",
          args: ["--force", "--deep", "--sign", "-", "--entitlements",
                 "{{prefix}}/share/pcem/PCem.entitlements", "{{prefix}}/PCem.app"],
          writable_paths: ["PCem.app"], writable_base: :prefix
    end
  end

  test do
    assert_match "PCem command line options", shell_output("#{bin}/pcem --help", 255)
  end
end
