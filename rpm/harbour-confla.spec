# Define Sailfish as it is absent
%if !0%{?fedora}
%define sailfishos 1
%endif

%if 0%{?sailfishos}
# "Harbour RPM packages should not provide anything."
%define __provides_exclude_from ^%{_datadir}/.*$
%endif

Name:       harbour-confla

Summary:    Conference schedule application
Version:    0.1.6
Release:    1
Group:      Qt/Qt
License:    GPLv3
URL:        https://github.com/jmlich/harbour-confla
Source0:    %{name}-%{version}.tar.bz2
Requires:   sailfishsilica-qt5 >= 0.10.9
Requires:   qt5-qtdeclarative-import-positioning
Requires:   qt5-qtdeclarative-import-localstorageplugin
Requires:   qt5-qtgraphicaleffects
Requires:   nemo-qml-plugin-notifications-qt5
Requires:   libkeepalive
BuildRequires:  pkgconfig(sailfishapp) >= 1.0.2
BuildRequires:  pkgconfig(Qt5Core)
BuildRequires:  pkgconfig(Qt5DBus)
BuildRequires:  pkgconfig(Qt5Qml)
BuildRequires:  pkgconfig(Qt5Quick)
BuildRequires:  pkgconfig(Qt5Sql)
BuildRequires:  pkgconfig(Qt5Positioning)
BuildRequires:  qt5-qttools-linguist
BuildRequires:  desktop-file-utils
BuildRequires:  cmake

%description
Conference schedule application for Sailfish OS

%if 0%{?_chum}
Title: Confla
Type: desktop-application
DeveloperName: Jozef Mlich
Categories:
 - Office
Custom:
  Repo: https://github.com/jmlich/harbour-confla
PackageIcon: https://raw.githubusercontent.com/jmlich/harbour-confla/master/icons/scalable/harbour-confla.svg
DescriptionMD: https://raw.githubusercontent.com/jmlich/harbour-confla/master/rpm/description.md
AIRating: B
Screenshots:
 - https://github.com/jmlich/harbour-confla/raw/master/screenshots/sailfishos/01-conference-list.png
 - https://github.com/jmlich/harbour-confla/raw/master/screenshots/sailfishos/02-openalt-conference.png
 - https://github.com/jmlich/harbour-confla/raw/master/screenshots/sailfishos/03-openalt-schedule-grid.png
 - https://github.com/jmlich/harbour-confla/raw/master/screenshots/sailfishos/04-openalt-favorites.png
 - https://github.com/jmlich/harbour-confla/raw/master/screenshots/sailfishos/05-openalt-talk.png
 - https://github.com/jmlich/harbour-confla/raw/master/screenshots/sailfishos/06-openalt-map.png
 - https://github.com/jmlich/harbour-confla/raw/master/screenshots/sailfishos/07-openalt-floor-plan.png
 - https://github.com/jmlich/harbour-confla/raw/master/screenshots/sailfishos/08-openalt-search.png
 - https://github.com/jmlich/harbour-confla/raw/master/screenshots/sailfishos/09-openalt-cover.png
Links:
  Homepage: https://github.com/jmlich/harbour-confla
  Bugtracker: https://github.com/jmlich/harbour-confla/issues
  Donation: https://liberapay.com/jmlich
%endif

%prep
%setup -q -n %{name}-%{version}

%build
%if 0%{?sailfishos}
    cmake \
        -DCMAKE_INSTALL_PREFIX:PATH='/usr' \
        -DFLAVOR=silica \
        -DGIT_VERSION='%{version}' \
        .
%else
    cmake \
        -DCMAKE_INSTALL_PREFIX:PATH='/usr' \
        -DFLAVOR=kirigami \
        -DGIT_VERSION='%{version}' \
        .
%endif

%cmake_build

%install
rm -rf %{buildroot}
%cmake_install

desktop-file-install --delete-original       \
  --dir %{buildroot}%{_datadir}/applications             \
   %{buildroot}%{_datadir}/applications/*.desktop

%files
%defattr(-,root,root,-)
%{_bindir}/%{name}
%{_datadir}/%{name}
%{_datadir}/applications/%{name}.desktop
%{_datadir}/icons/hicolor/*/apps/%{name}.png
%{_datadir}/icons/hicolor/scalable/apps/%{name}.svg
