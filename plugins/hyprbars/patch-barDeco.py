#!/usr/bin/env python3
"""Patch hyprbars/barDeco.cpp to clip renderRect strictly to the titlebar box."""
import sys
from pathlib import Path

OLD_BLOCK = """    g_pHyprOpenGL->scissor(ctx, titleBarBox);

    if (ROUNDING) {
        // the +1 is a shit garbage temp fix until renderRect supports an alpha matte
        CBox windowBox = {PWINDOW->position(Desktop::View::IGeometric::GEOMETRIC_CURRENT).x + PWINDOW->presentation().floatingOffset().x - pMonitor->m_position.x + 1,
                          PWINDOW->position(Desktop::View::IGeometric::GEOMETRIC_CURRENT).y + PWINDOW->presentation().floatingOffset().y - pMonitor->m_position.y + 1,
                          PWINDOW->size(Desktop::View::IGeometric::GEOMETRIC_CURRENT).x - 2, PWINDOW->size(Desktop::View::IGeometric::GEOMETRIC_CURRENT).y - 2};

        if (windowBox.w < 1 || windowBox.h < 1)
            return;

        glClearStencil(0);
        glClear(GL_STENCIL_BUFFER_BIT);

        g_pHyprOpenGL->setCapStatus(GL_STENCIL_TEST, true);

        glStencilFunc(GL_ALWAYS, 1, -1);
        glStencilOp(GL_KEEP, GL_KEEP, GL_REPLACE);

        glColorMask(GL_FALSE, GL_FALSE, GL_FALSE, GL_FALSE);

        windowBox.translate(WORKSPACEOFFSET).scale(pMonitor->m_scale).round();
        g_pHyprOpenGL->renderRect(ctx, windowBox, CHyprColor(0, 0, 0, 0),
                                  CHyprOpenGLImpl::SRectRenderData{.round = sc<int>(scaledRounding), .roundingPower = m_pWindow->presentation().roundingPower()});
        glColorMask(GL_TRUE, GL_TRUE, GL_TRUE, GL_TRUE);

        glStencilFunc(GL_NOTEQUAL, 1, -1);
        glStencilOp(GL_KEEP, GL_KEEP, GL_REPLACE);
    }

    if (SHOULDBLUR)
        g_pHyprOpenGL->renderRect(
            ctx, titleBarBox, color,
            CHyprOpenGLImpl::SRectRenderData{.round = sc<int>(scaledRounding), .roundingPower = m_pWindow->presentation().roundingPower(), .blur = true, .blurA = a});
    else
        g_pHyprOpenGL->renderRect(ctx, titleBarBox, color,
                                  CHyprOpenGLImpl::SRectRenderData{.round = sc<int>(scaledRounding), .roundingPower = m_pWindow->presentation().roundingPower()});"""

NEW_BLOCK = """    CBox scissorBox = {DECOBOX.x - pMonitor->m_position.x, DECOBOX.y - pMonitor->m_position.y, DECOBOX.w, DECOBOX.h};
    scissorBox.translate(PWINDOW->presentation().floatingOffset()).scale(pMonitor->m_scale).round();
    if (scissorBox.w < 1 || scissorBox.h < 1)
        return;

    g_pHyprOpenGL->scissor(ctx, scissorBox);

    CRegion barClipRegion{scissorBox};
    if (SHOULDBLUR)
        g_pHyprOpenGL->renderRect(
            ctx, titleBarBox, color,
            CHyprOpenGLImpl::SRectRenderData{.damage = &barClipRegion, .round = sc<int>(scaledRounding), .roundingPower = m_pWindow->presentation().roundingPower(), .blur = true, .blurA = a});
    else
        g_pHyprOpenGL->renderRect(
            ctx, titleBarBox, color,
            CHyprOpenGLImpl::SRectRenderData{.damage = &barClipRegion, .round = sc<int>(scaledRounding), .roundingPower = m_pWindow->presentation().roundingPower()});"""

OLD_CLEANUP = """    if (ROUNDING) {
        // cleanup stencil
        glClearStencil(0);
        glClear(GL_STENCIL_BUFFER_BIT);
        g_pHyprOpenGL->setCapStatus(GL_STENCIL_TEST, false);
        glStencilMask(-1);
        glStencilFunc(GL_ALWAYS, 1, 0xFF);
    }

"""


def main() -> int:
    if len(sys.argv) != 2:
        print(f"Usage: {sys.argv[0]} <path/to/barDeco.cpp>", file=sys.stderr)
        return 1

    path = Path(sys.argv[1])
    src = path.read_text(encoding="utf-8")

    if OLD_BLOCK not in src or OLD_CLEANUP not in src:
        print(
            f"[patch-barDeco] Warning: target snippet not found in {path}; skipping patch.",
            file=sys.stderr,
        )
        return 0

    patched = src.replace(OLD_BLOCK, NEW_BLOCK, 1).replace(OLD_CLEANUP, "", 1)
    path.write_text(patched, encoding="utf-8")
    print(f"[patch-barDeco] Patched {path} successfully.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
