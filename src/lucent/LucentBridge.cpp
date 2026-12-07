// Lucent: the interface's `lucent` object (include/veyra/ui/LucentBridge.h).
#include "veyra/ui/LucentBridge.h"

#include "veyra/Log.h"
#include "veyra/LucentMedia.h"
#include "veyra/LucentReShade.h"

#include <QCoreApplication>
#include <QDateTime>
#include <QCryptographicHash>
#include <QDesktopServices>
#include <QFileDialog>
#include <QImage>
#include <QImageReader>
#include <QPainter>
#include <QPainterPath>
#include <QStandardPaths>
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

QString LucentBridge::importGameIcon(const QString& title) {
    const QString start = QStandardPaths::writableLocation(QStandardPaths::PicturesLocation);
    // Only what this Qt can read (WebP needs Qt's image formats module, which the build may not have).
    const QList<QByteArray> readable = QImageReader::supportedImageFormats();
    QStringList patterns;
    for (const char* ext : {"png", "jpg", "jpeg", "webp", "bmp", "gif"})
        if (readable.contains(QByteArray(ext))) patterns << QStringLiteral("*.") + QString::fromLatin1(ext);
    const QString file = QFileDialog::getOpenFileName(nullptr, title, start,
        QStringLiteral("Images (%1)").arg(patterns.join(QLatin1Char(' '))));
    if (file.isEmpty()) return {};
    QImageReader reader(file);
    reader.setAutoTransform(true);
    // A picture of any size is read at no more than 2048 px a side (a 50-megapixel photo is not decoded whole).
    const QSize full = reader.size();
    if (full.isValid() && (full.width() > 2048 || full.height() > 2048))
        reader.setScaledSize(full.scaled(2048, 2048, Qt::KeepAspectRatio));
    const QImage picture = reader.read();
    if (picture.isNull()) {
        veyra::log::warn("game-tiles", std::format("icon not readable: {}", reader.errorString().toStdString()));
        return {};
    }
    // The middle square, at 512 x 512, with the corners of a tile (Theme.rCard 16 on a 128 px tile).
    const int side = std::min(picture.width(), picture.height());
    const QImage square = picture.copy((picture.width() - side) / 2, (picture.height() - side) / 2, side, side)
                              .scaled(512, 512, Qt::IgnoreAspectRatio, Qt::SmoothTransformation)
                              .convertToFormat(QImage::Format_ARGB32_Premultiplied);
    QImage icon(512, 512, QImage::Format_ARGB32_Premultiplied);
    icon.fill(Qt::transparent);
    {
        QPainter painter(&icon);
        painter.setRenderHint(QPainter::Antialiasing, true);
        painter.setRenderHint(QPainter::SmoothPixmapTransform, true);
        QPainterPath rounded;
        rounded.addRoundedRect(QRectF(0, 0, 512, 512), 64, 64);
        painter.setClipPath(rounded);
        painter.drawImage(0, 0, square);
    }
    const QString base = dataDir_.isEmpty() ? QStandardPaths::writableLocation(QStandardPaths::AppLocalDataLocation) : dataDir_;
    QDir dir(QDir(base).filePath(QStringLiteral("game-icons")));
    if (!dir.exists() && !dir.mkpath(QStringLiteral("."))) {
        veyra::log::warn("game-tiles", "could not make the game-icons folder");
        return {};
    }
    const QByteArray id = QCryptographicHash::hash((file + QString::number(QDateTime::currentMSecsSinceEpoch())).toUtf8(),
                                                   QCryptographicHash::Sha1).toHex().left(16);
    const QString out = dir.filePath(QString::fromLatin1(id) + QStringLiteral(".png"));
    if (!icon.save(out, "PNG")) {
        veyra::log::warn("game-tiles", "could not save the icon");
        return {};
    }
    veyra::log::info("game-tiles", std::format("icon made from a {}x{} picture", picture.width(), picture.height()));
    return QUrl::fromLocalFile(out).toString();
}

bool LucentBridge::removeGameIcon(const QString& url) {
    const QString path = QUrl(url).toLocalFile();
    if (path.isEmpty()) return false;
    const QFileInfo info(path);
    // Only Lucent's own copies: a file in a game-icons folder.
    if (info.dir().dirName() != QLatin1String("game-icons") || info.suffix().compare(QLatin1String("png"), Qt::CaseInsensitive) != 0)
        return false;
    return QFile::remove(info.absoluteFilePath());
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
