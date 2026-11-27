#define WLR_USE_UNSTABLE

#include <hyprland/src/plugins/PluginAPI.hpp>
#include <hyprland/src/Compositor.hpp>
#include <hyprland/src/config/shared/actions/ConfigActions.hpp>
#include <hyprland/src/desktop/view/window/Window.hpp>
#include <hyprland/src/event/EventBus.hpp>
#include <hyprland/src/layout/LayoutManager.hpp>
#include <hyprland/src/managers/fullscreen/FullscreenTypes.hpp>
#include <hyprland/src/managers/input/InputManager.hpp>
#include <hyprland/src/output/Monitor.hpp>
#include <hyprland/src/render/OpenGL.hpp>
#include <hyprland/src/render/Renderer.hpp>
#include <hyprland/src/render/pass/BorderPassElement.hpp>
#include <hyprland/src/render/pass/RectPassElement.hpp>
#include <hyprland/src/state/MonitorState.hpp>
#include <hyprland/src/version.h>

#include <algorithm>
#include <cmath>
#include <stdexcept>

inline HANDLE PHANDLE = nullptr;

namespace {
    enum eSnapZone {
        SNAP_NONE = 0,
        SNAP_LEFT,
        SNAP_RIGHT,
        SNAP_MAXIMIZE,
        SNAP_TOP_LEFT,
        SNAP_TOP_RIGHT,
        SNAP_BOTTOM_LEFT,
        SNAP_BOTTOM_RIGHT,
    };

    struct SAeroSnapState {
        eSnapZone           activeZone = SNAP_NONE;
        CBox                previewBoxGlobal{};
        PHLMONITORREF       previewMonitor;
        PHLWINDOWREF        draggedWindow;

        CHyprSignalListener motionListener;
        CHyprSignalListener endedListener;
        CHyprSignalListener renderListener;
    };

    UP<SAeroSnapState> g_pState;

    PHLMONITOR findMonitorAt(const Vector2D& pos, PHLWINDOW fallbackWin) {
        for (const auto& m : State::monitorState()->monitors()) {
            if (!m || !m->m_enabled)
                continue;
            if (CBox{m->m_position, m->m_size}.containsPoint(pos))
                return m;
        }
        return fallbackWin ? fallbackWin->m_monitor.lock() : nullptr;
    }

    eSnapZone detectSnapZone(const Vector2D& mouse, PHLMONITOR mon) {
        constexpr double EDGE   = 16.0;
        constexpr double CORNER = 80.0;

        const double monLeft   = mon->m_position.x;
        const double monTop    = mon->m_position.y;
        const double monRight  = monLeft + mon->m_size.x;
        const double monBottom = monTop + mon->m_size.y;

        const bool atLeft   = mouse.x <= monLeft + EDGE;
        const bool atRight  = mouse.x >= monRight - EDGE;
        const bool atTop    = mouse.y <= monTop + EDGE;
        const bool atBottom = mouse.y >= monBottom - EDGE;

        const bool nearLeft   = mouse.x <= monLeft + CORNER;
        const bool nearRight  = mouse.x >= monRight - CORNER;
        const bool nearTop    = mouse.y <= monTop + CORNER;
        const bool nearBottom = mouse.y >= monBottom - CORNER;

        if ((atLeft || atTop) && nearLeft && nearTop)
            return SNAP_TOP_LEFT;
        if ((atRight || atTop) && nearRight && nearTop)
            return SNAP_TOP_RIGHT;
        if ((atLeft || atBottom) && nearLeft && nearBottom)
            return SNAP_BOTTOM_LEFT;
        if ((atRight || atBottom) && nearRight && nearBottom)
            return SNAP_BOTTOM_RIGHT;

        if (atLeft)
            return SNAP_LEFT;
        if (atRight)
            return SNAP_RIGHT;
        if (atTop)
            return SNAP_MAXIMIZE;

        return SNAP_NONE;
    }

    CBox computeOuterBox(eSnapZone zone, PHLMONITOR mon) {
        CBox usable = mon->m_reservedArea.apply(CBox{mon->m_position, mon->m_size});

        constexpr double GAP   = 4.0;
        const double     ux    = usable.x;
        const double     uy    = usable.y;
        const double     uw    = usable.w;
        const double     uh    = usable.h;
        const double     halfW = (uw - GAP * 3.0) / 2.0;
        const double     halfH = (uh - GAP * 3.0) / 2.0;

        switch (zone) {
            case SNAP_MAXIMIZE:
                return CBox{ux + GAP, uy + GAP, uw - GAP * 2.0, uh - GAP * 2.0};
            case SNAP_LEFT:
                return CBox{ux + GAP, uy + GAP, halfW, uh - GAP * 2.0};
            case SNAP_RIGHT:
                return CBox{ux + GAP * 2.0 + halfW, uy + GAP, halfW, uh - GAP * 2.0};
            case SNAP_TOP_LEFT:
                return CBox{ux + GAP, uy + GAP, halfW, halfH};
            case SNAP_TOP_RIGHT:
                return CBox{ux + GAP * 2.0 + halfW, uy + GAP, halfW, halfH};
            case SNAP_BOTTOM_LEFT:
                return CBox{ux + GAP, uy + GAP * 2.0 + halfH, halfW, halfH};
            case SNAP_BOTTOM_RIGHT:
                return CBox{ux + GAP * 2.0 + halfW, uy + GAP * 2.0 + halfH, halfW, halfH};
            default:
                return {};
        }
    }

    bool boxesDiffer(const CBox& a, const CBox& b) {
        return a.x != b.x || a.y != b.y || a.w != b.w || a.h != b.h;
    }

    void clearPreview() {
        if (!g_pState)
            return;
        if (g_pState->activeZone != SNAP_NONE && g_pHyprRenderer)
            g_pHyprRenderer->damageBox(g_pState->previewBoxGlobal.copy().expand(16));
        g_pState->activeZone = SNAP_NONE;
        g_pState->previewMonitor.reset();
    }

    void onDragMotion() {
        if (!g_pState || !g_layoutManager || !g_layoutManager->dragController())
            return;

        const auto& dc = g_layoutManager->dragController();
        if (dc->mode() != MBIND_MOVE) {
            clearPreview();
            g_pState->draggedWindow.reset();
            return;
        }

        const auto target = dc->target();
        if (!target) {
            clearPreview();
            return;
        }

        const PHLWINDOW win = target->window();
        if (!win || !win->isFloating()) {
            clearPreview();
            return;
        }

        g_pState->draggedWindow = win;

        const Vector2D   mouse = g_pInputManager->getMouseCoordsInternal();
        const PHLMONITOR mon   = findMonitorAt(mouse, win);
        if (!mon) {
            clearPreview();
            return;
        }

        const eSnapZone zone = detectSnapZone(mouse, mon);
        if (zone == SNAP_NONE) {
            clearPreview();
            return;
        }

        const CBox newBox = computeOuterBox(zone, mon);
        if (zone != g_pState->activeZone || boxesDiffer(newBox, g_pState->previewBoxGlobal) || g_pState->previewMonitor.lock() != mon) {
            if (g_pState->activeZone != SNAP_NONE && g_pHyprRenderer)
                g_pHyprRenderer->damageBox(g_pState->previewBoxGlobal.copy().expand(16));

            g_pState->activeZone       = zone;
            g_pState->previewBoxGlobal = newBox;
            g_pState->previewMonitor   = mon;

            if (g_pHyprRenderer)
                g_pHyprRenderer->damageBox(g_pState->previewBoxGlobal.copy().expand(16));
        }
    }

    void onDragEnded() {
        if (!g_pState)
            return;

        const eSnapZone  zone = g_pState->activeZone;
        const PHLMONITOR mon  = g_pState->previewMonitor.lock();
        const PHLWINDOW  win  = g_pState->draggedWindow.lock();

        clearPreview();
        g_pState->draggedWindow.reset();

        if (zone == SNAP_NONE || !win || !mon || !win->isFloating())
            return;

        if (zone == SNAP_MAXIMIZE) {
            (void)Config::Actions::fullscreenWindow(Fullscreen::FSMODE_MAXIMIZED, false, win);
            return;
        }

        const CBox     outerBox = computeOuterBox(zone, mon);
        const auto     ext      = win->getFullWindowReservedArea();
        const Vector2D clientPos{
            std::round(outerBox.x + ext.topLeft.x),
            std::round(outerBox.y + ext.topLeft.y),
        };
        const Vector2D clientSize{
            std::round(std::max(120.0, outerBox.w - ext.topLeft.x - ext.bottomRight.x)),
            std::round(std::max(90.0, outerBox.h - ext.topLeft.y - ext.bottomRight.y)),
        };

        (void)Config::Actions::resize(clientSize, false, win);
        (void)Config::Actions::move(clientPos, false, win);
    }

    void onRenderStage(Event::SRenderStageEvent e) {
        if (!g_pState || e.stage != RENDER_POST_WINDOWS || g_pState->activeZone == SNAP_NONE || !e.context.has_value())
            return;

        const auto mon = g_pState->previewMonitor.lock();
        if (!mon || e.monitor != mon)
            return;

        auto&      ctx      = e.context->get();
        const CBox localBox = g_pState->previewBoxGlobal.copy().translate(-mon->m_position).scale(mon->m_scale).round();

        CRectPassElement::SRectData rectData;
        rectData.box           = localBox;
        rectData.color         = CHyprColor{0.35, 0.65, 1.0, 0.22};
        rectData.round         = std::lround(14 * mon->m_scale);
        rectData.roundingPower = 2.5f;
        rectData.blur          = true;
        Render::IHyprRenderer::addPassElement(ctx, makeUnique<CRectPassElement>(rectData));

        CBorderPassElement::SBorderData borderData;
        borderData.box           = localBox;
        borderData.grad1         = Config::CGradientValueData(CHyprColor{0.55, 0.82, 1.0, 0.78});
        borderData.round         = std::lround(14 * mon->m_scale);
        borderData.roundingPower = 2.5f;
        borderData.borderSize    = std::max(1, static_cast<int>(std::lround(2 * mon->m_scale)));
        Render::IHyprRenderer::addPassElement(ctx, makeUnique<CBorderPassElement>(borderData));
    }
} // namespace

APICALL EXPORT std::string PLUGIN_API_VERSION() {
    return HYPRLAND_API_VERSION;
}

APICALL EXPORT PLUGIN_DESCRIPTION_INFO PLUGIN_INIT(HANDLE handle) {
    PHANDLE = handle;

    const std::string HASH        = __hyprland_api_get_hash();
    const std::string CLIENT_HASH = __hyprland_api_get_client_hash();

    if (HASH != CLIENT_HASH) {
        HyprlandAPI::addNotification(PHANDLE, "[aerosnap] Failure in initialization: Version mismatch",
                                     CHyprColor{1.0, 0.2, 0.2, 1.0}, 5000);
        throw std::runtime_error("[aerosnap] Version mismatch");
    }

    g_pState = makeUnique<SAeroSnapState>();

    g_pState->motionListener = g_layoutManager->dragController()->m_events.motion.listen([]() { onDragMotion(); });
    g_pState->endedListener  = g_layoutManager->dragController()->m_events.ended.listen([]() { onDragEnded(); });
    g_pState->renderListener = Event::bus()->m_events.render.stage.listen([](Event::SRenderStageEvent e) { onRenderStage(e); });

    return {"aerosnap", "Windows-style drag-to-edge Aero Snap with preview overlay", "hzzmonet", "1.0"};
}

APICALL EXPORT void PLUGIN_EXIT() {
    clearPreview();
    g_pState.reset();
}
