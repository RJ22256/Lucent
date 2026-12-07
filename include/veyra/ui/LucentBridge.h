// Lucent: what the interface asks of Lucent's own parts, as the context property `lucent` (main.cpp).
// ReShade (veyra/LucentReShade.h), the media gallery (veyra/LucentMedia.h) and the bundled font.
// The interface tests run without it: QML reads it as `typeof lucent !== "undefined" ? lucent : null`.
#pragma once

#include <QObject>
#include <QString>
#include <QVariantList>

namespace veyra::ui {

class LucentBridge : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool reshadeAvailable READ reshadeAvailable NOTIFY reshadeChanged)
    Q_PROPERTY(bool reshadeEnabled READ reshadeEnabled NOTIFY reshadeChanged)
    Q_PROPERTY(bool reshadeLoaded READ reshadeLoaded NOTIFY reshadeChanged)
    Q_PROPERTY(bool reshadeRestartNeeded READ reshadeRestartNeeded NOTIFY reshadeChanged)
    Q_PROPERTY(QString reshadeVersion READ reshadeVersion NOTIFY reshadeChanged)
    Q_PROPERTY(QString reshadeKey READ reshadeKey CONSTANT)
    Q_PROPERTY(QString fontFamily READ fontFamily CONSTANT)
public:
    explicit LucentBridge(QString appDir, QString fontFamily, QObject* parent = nullptr);

    bool reshadeAvailable() const;
    bool reshadeEnabled() const;
    bool reshadeLoaded() const;
    // Switched on or off since this run started: it takes effect when Lucent next starts.
    bool reshadeRestartNeeded() const;
    QString reshadeVersion() const;
    QString reshadeKey() const;
    QString fontFamily() const { return fontFamily_; }

    Q_INVOKABLE bool setReshadeEnabled(bool on);
    Q_INVOKABLE void openReshadeFolder() const;
    // The gallery: pictures and videos in `folder`, newest first, at most `limit` (0: all). Each entry is
    // { name, path, url, kind: "image" | "video", modified (ms), size (text) }.
    Q_INVOKABLE QVariantList listMedia(const QString& folder, int limit) const;
    Q_INVOKABLE void openFile(const QString& path) const;
    Q_INVOKABLE void showInFolder(const QString& path) const;
    // To the Recycle Bin, never deleted outright.
    Q_INVOKABLE bool recycleFile(const QString& path) const;
    // Game tiles (LucentGames.js): asks for a picture (Windows' own file dialog, titled `title`), makes a square
    // icon of it with rounded corners in the data folder's game-icons, and returns its file URL ("" when nothing
    // was chosen or the picture could not be read). The original file is never changed or needed again.
    Q_INVOKABLE QString importGameIcon(const QString& title);
    // Deletes an icon importGameIcon made (only files in game-icons).
    Q_INVOKABLE bool removeGameIcon(const QString& url);
    // main.cpp: where this run keeps its settings (the game icons go beside them).
    void setDataDirectory(const QString& dir) { dataDir_ = dir; }

    // Starts a hidden helper that waits for this process to end and then starts Lucent again. True when it
    // started: the interface then closes the main window (the engine's teardown runs as on any close).
    Q_INVOKABLE bool restart() const;

    // main.cpp, after ReShade was loaded (or not).
    void refresh() { emit reshadeChanged(); }

signals:
    void reshadeChanged();

private:
    QString appDir_;
    QString fontFamily_;
    QString dataDir_;
};

}  // namespace veyra::ui
