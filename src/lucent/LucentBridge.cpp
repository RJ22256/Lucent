// Lucent: the interface's `lucent` object (include/veyra/ui/LucentBridge.h).
#include "veyra/ui/LucentBridge.h"

#include "veyra/Log.h"
#include "veyra/LucentMedia.h"
#include "veyra/LucentReShade.h"

#include <QCoreApplication>
#include <QDateTime>
#include <QDesktopServices>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QProcess>
#include <QUrl>
#include <QVariantMap>

#include <algorithm>
#include <format>

namespace veyra::ui {
namespace rs = lucent::reshade_setup;

namespace {
QString folderPath(const QString& appDir) { return QDir(appDir).filePath(QString::fromLatin1(rs::kFolder)); }
QString inFolder(const QString& appDir, const char* name) { return QDir(folderPath(appDir)).filePath(QString::fromLatin1(name)); }
}  // namespace

LucentBridge::LucentBridge(QString appDir, QString fontFamily, QObject* parent)
    : QObject(parent), appDir_(std::move(appDir)), fontFamily_(std::move(fontFamily)) {}

bool LucentBridge::reshadeAvailable() const { return QFileInfo::exists(inFolder(appDir_, rs::kDll)); }
bool LucentBridge::reshadeEnabled() const { return QFileInfo::exists(inFolder(appDir_, rs::kMarker)); }
bool LucentBridge::reshadeLoaded() const { return rs::lastResult().loaded; }
bool LucentBridge::reshadeRestartNeeded() const { return reshadeAvailable() && reshadeEnabled() != reshadeLoaded(); }
QString LucentBridge::reshadeKey() const { return QString::fromLatin1(rs::kOverlayKeyName); }

QString LucentBridge::reshadeVersion() const {
    if (!rs::lastResult().version.empty()) return QString::fromStdString(rs::lastResult().version);
    return reshadeAvailable() ? QStringLiteral("6.8") : QString();
}

bool LucentBridge::setReshadeEnabled(bool on) {
    const QString marker = inFolder(appDir_, rs::kMarker);
    bool ok = true;
    if (on && !QFileInfo::exists(marker)) {
        QFile f(marker);
        ok = f.open(QIODevice::WriteOnly) &&
             f.write("ReShade is switched on for Lucent (Settings, Control Center or Setup). Delete this file to switch it off.\r\n") > 0;
    } else if (!on && QFileInfo::exists(marker)) {
        ok = QFile::remove(marker);
    }
    veyra::log::info("reshade", std::format("switched {} from the interface: {}", on ? "on" : "off", ok ? "ok" : "FAILED"));
    emit reshadeChanged();
    return ok;
}

void LucentBridge::openReshadeFolder() const {
    QDesktopServices::openUrl(QUrl::fromLocalFile(folderPath(appDir_)));
}

QVariantList LucentBridge::listMedia(const QString& folder, int limit) const {
    QVariantList out;
    if (folder.isEmpty()) return out;
    const QDir dir(folder);
    if (!dir.exists()) return out;
    std::vector<lucent::media::Entry> entries;
    const auto infos = dir.entryInfoList(QDir::Files | QDir::NoDotAndDotDot | QDir::Readable, QDir::NoSort);
    entries.reserve(size_t(infos.size()));
    for (const QFileInfo& info : infos) {
        const std::string name = info.fileName().toStdString();
        entries.push_back({name, info.absoluteFilePath().toStdString(), info.lastModified().toMSecsSinceEpoch(), info.size(),
                           lucent::media::kindOf(name)});
    }
    for (const auto& e : lucent::media::arrange(std::move(entries), size_t(std::max(0, limit)))) {
        QVariantMap m;
        const QString path = QString::fromStdString(e.path);
        m.insert(QStringLiteral("name"), QString::fromStdString(e.name));
        m.insert(QStringLiteral("path"), QDir::toNativeSeparators(path));
        m.insert(QStringLiteral("url"), QUrl::fromLocalFile(path).toString());
        m.insert(QStringLiteral("kind"), e.kind == lucent::media::Kind::Video ? QStringLiteral("video") : QStringLiteral("image"));
        m.insert(QStringLiteral("modified"), double(e.modified));
        m.insert(QStringLiteral("size"), QString::fromStdString(lucent::media::sizeText(e.bytes)));
        out.push_back(m);
    }
    return out;
}

void LucentBridge::openFile(const QString& path) const {
    QDesktopServices::openUrl(QUrl::fromLocalFile(path));
}

void LucentBridge::showInFolder(const QString& path) const {
    QProcess::startDetached(QStringLiteral("explorer.exe"), {QStringLiteral("/select,") + QDir::toNativeSeparators(path)});
}

bool LucentBridge::recycleFile(const QString& path) const {
    const bool ok = QFile::moveToTrash(path);
    veyra::log::info("gallery", std::format("to the Recycle Bin: {}", ok ? "ok" : "FAILED"));
    return ok;
}

bool LucentBridge::restart() const {
    const QString exe = QDir::toNativeSeparators(QCoreApplication::applicationFilePath());
    QString quoted = exe;
    quoted.replace(QLatin1Char('\''), QStringLiteral("''"));
    const QString command = QStringLiteral("Wait-Process -Id %1 -ErrorAction SilentlyContinue; Start-Process -FilePath '%2'")
                                .arg(QCoreApplication::applicationPid()).arg(quoted);
    const bool started = QProcess::startDetached(QStringLiteral("powershell.exe"),
        {QStringLiteral("-NoProfile"), QStringLiteral("-WindowStyle"), QStringLiteral("Hidden"), QStringLiteral("-Command"), command});
    veyra::log::info("app", std::format("restart asked from the interface: helper started={}", started));
    return started;   // the interface then closes the window, which runs the engine's own teardown
}

}  // namespace veyra::ui
