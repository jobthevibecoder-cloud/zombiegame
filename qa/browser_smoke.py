#!/usr/bin/env python3
"""Browser smoke test for an exported Godot Web build. Requires Playwright + Chromium."""
from __future__ import annotations

import argparse
import json
import subprocess
import sys
import time
from pathlib import Path
from urllib.request import urlopen

ROOT = Path(__file__).resolve().parents[1]
DEFAULT_WEB_DIR = ROOT / "build" / "web"
EVIDENCE_DIR = ROOT / "qa" / "evidence"


def wait_for_state(page, expression: str, *, timeout: int):
    """Include the pending condition and game state in browser timeout reports."""
    print(f"QA wait: {expression.strip()[:180]}", flush=True)
    try:
        return page.wait_for_function(expression, timeout=timeout)
    except Exception:
        try:
            snapshot = page.evaluate("window.sirenZeroQASnapshot || 'no snapshot'")
            print(f"QA timeout snapshot: {snapshot}", file=sys.stderr, flush=True)
            canvas = page.evaluate("Array.from(document.querySelectorAll('canvas')).map(c => ({width:c.width,height:c.height,rect:c.getBoundingClientRect().toJSON()}))")
            print(f"QA timeout canvases: {canvas}", file=sys.stderr, flush=True)
        except Exception as snapshot_error:
            print(f"QA snapshot unavailable: {snapshot_error}", file=sys.stderr, flush=True)
        raise


def sample_frame_cadence(page, duration_ms: int = 1500) -> dict:
    """Measure browser callback cadence. This does not measure GPU frame time."""
    return page.evaluate(
        """duration => new Promise(resolve => {
            const intervals = [];
            let first = 0, previous = 0, finished = false;
            function finish(timedOut) {
                if (finished) return;
                finished = true;
                const sorted = [...intervals].sort((a, b) => a - b);
                const percentile = p => sorted.length
                    ? Math.round(sorted[Math.min(sorted.length - 1, Math.floor(p * sorted.length))] * 100) / 100
                    : null;
                resolve({samples: sorted.length, p50_ms: percentile(0.50),
                    p95_ms: percentile(0.95), timed_out: timedOut});
            }
            function tick(now) {
                if (finished) return;
                if (!first) first = now;
                if (previous) intervals.push(now - previous);
                previous = now;
                if (now - first >= duration) finish(false);
                else requestAnimationFrame(tick);
            }
            requestAnimationFrame(tick);
            setTimeout(() => finish(true), duration + 5000);
        })""",
        duration_ms,
    )


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--port", type=int, default=8765)
    parser.add_argument("--timeout", type=int, default=60)
    parser.add_argument("--web-dir", type=Path, default=DEFAULT_WEB_DIR)
    parser.add_argument("--gameplay", action="store_true", help="Require the debug-only browser QA bridge and exercise movement/save input paths.")
    parser.add_argument("--evidence-prefix", default="web_browser")
    args = parser.parse_args()
    web_dir = args.web_dir.resolve()
    prefix = args.evidence_prefix

    try:
        from playwright.sync_api import sync_playwright
    except ImportError:
        print("BROWSER SMOKE BLOCKED: install playwright and Chromium first.", file=sys.stderr)
        return 2

    if not (web_dir / "index.html").is_file():
        print(f"BROWSER SMOKE BLOCKED: {web_dir / 'index.html'} does not exist.", file=sys.stderr)
        return 2

    server = subprocess.Popen(
        [sys.executable, "-m", "http.server", str(args.port), "--directory", str(web_dir)],
        cwd=ROOT,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )
    started = time.perf_counter()
    try:
        url = f"http://127.0.0.1:{args.port}/index.html"
        for _ in range(50):
            try:
                with urlopen(url, timeout=1) as response:
                    if response.status == 200:
                        break
            except Exception:
                time.sleep(0.2)
        else:
            raise RuntimeError("Local web server did not become ready")

        EVIDENCE_DIR.mkdir(parents=True, exist_ok=True)
        errors: list[str] = []
        with sync_playwright() as playwright:
            browser = playwright.chromium.launch(
                headless=True,
                args=[
                    "--no-sandbox",
                    "--disable-dev-shm-usage",
                    "--enable-webgl",
                    "--ignore-gpu-blocklist",
                    "--use-gl=angle",
                    "--use-angle=swiftshader",
                ],
            )
            page = browser.new_page(viewport={"width": 1280, "height": 720}, device_scale_factor=1)
            page.on("pageerror", lambda exc: errors.append(f"pageerror: {exc}"))
            page.on("console", lambda msg: errors.append(f"console error: {msg.text}") if msg.type == "error" else None)
            page.goto(url, wait_until="load", timeout=args.timeout * 1000)
            page.wait_for_selector("canvas", timeout=args.timeout * 1000)
            wait_for_state(page, 
                "() => { const c = document.querySelector('canvas'); return !!c && c.width > 0 && c.height > 0; }",
                timeout=args.timeout * 1000,
            )
            # Let the first frames finish before capturing the actual canvas presentation.
            page.wait_for_timeout(3500)
            canvas = page.locator("canvas").first
            canvas_box = canvas.bounding_box()
            if not canvas_box or canvas_box["width"] < 320 or canvas_box["height"] < 240:
                raise AssertionError(f"Canvas dimensions are unexpectedly small: {canvas_box}")
            page.screenshot(path=str(EVIDENCE_DIR / f"{prefix}_desktop_startup.png"), full_page=True)

            frame_cadence: dict[str, object] = {}
            gameplay_result: dict[str, object] = {"tested": False}
            if args.gameplay:
                wait_for_state(page, "() => window.sirenZeroQABridgeReady === true", timeout=args.timeout * 1000)
                page.evaluate("window.sirenZeroQACommand(JSON.stringify({action:'checkpoint', name:'fresh_start', seed:41027}));")
                wait_for_state(page, 
                    "() => { try { return JSON.parse(window.sirenZeroQASnapshot || '{}').game_active === true; } catch { return false; } }",
                    timeout=args.timeout * 1000,
                )
                before = page.evaluate("JSON.parse(window.sirenZeroQASnapshot)")
                if not before.get("player", {}).get("active", False):
                    raise AssertionError(f"Player was not active after fresh-start checkpoint: {before}")

                page.keyboard.press("m")
                wait_for_state(page, "() => { try { return JSON.parse(window.sirenZeroQASnapshot || '{}').paused === true; } catch { return false; } }", timeout=args.timeout * 1000)
                page.keyboard.press("m")
                wait_for_state(page, "() => { try { return JSON.parse(window.sirenZeroQASnapshot || '{}').paused === false; } catch { return false; } }", timeout=args.timeout * 1000)

                page.evaluate("window.sirenZeroQACommand(JSON.stringify({action:'key_down', key:'W'}));")
                page.wait_for_timeout(1200)
                page.evaluate("window.sirenZeroQACommand(JSON.stringify({action:'key_up', key:'W'}));")
                page.wait_for_timeout(650)
                page.evaluate("window.sirenZeroQASnapshotRequest();")
                wait_for_state(page, 
                    "() => { try { return JSON.parse(window.sirenZeroQASnapshot || '{}').player?.position?.length === 3; } catch { return false; } }",
                    timeout=args.timeout * 1000,
                )
                after = page.evaluate("JSON.parse(window.sirenZeroQASnapshot)")
                before_position = before["player"]["position"]
                gameplay_result["desktop_render_metrics"] = after.get("performance", {})
                after_position = after["player"]["position"]
                movement_delta = sum(abs(float(a) - float(b)) for a, b in zip(before_position, after_position))
                if movement_delta <= 0.2:
                    raise AssertionError(f"W input did not move the player. before={before_position} after={after_position}")

                page.evaluate("window.sirenZeroQACommand(JSON.stringify({action:'save'}));")
                wait_for_state(page, 
                    "() => { try { return JSON.parse(window.sirenZeroQASnapshot || '{}').save_exists === true; } catch { return false; } }",
                    timeout=args.timeout * 1000,
                )
                saved_snapshot = page.evaluate("JSON.parse(window.sirenZeroQASnapshot)")
                saved_position = saved_snapshot.get("player", {}).get("position", [])
                saved_mission_id = saved_snapshot.get("mission", {}).get("id")
                page.screenshot(path=str(EVIDENCE_DIR / f"{prefix}_desktop_gameplay.png"), full_page=True)
                frame_cadence["desktop"] = sample_frame_cadence(page)

                # Web user:// data is backed by browser IndexedDB. A fresh page load
                # must still see the save before Continue is requested.
                page.reload(wait_until="load", timeout=args.timeout * 1000)
                page.wait_for_selector("canvas", timeout=args.timeout * 1000)
                wait_for_state(page, "() => window.sirenZeroQABridgeReady === true", timeout=args.timeout * 1000)
                page.evaluate("window.sirenZeroQASnapshotRequest();")
                wait_for_state(page, 
                    "() => { try { return JSON.parse(window.sirenZeroQASnapshot || '{}').save_exists === true; } catch { return false; } }",
                    timeout=args.timeout * 1000,
                )
                reloaded_snapshot = page.evaluate("JSON.parse(window.sirenZeroQASnapshot)")
                if reloaded_snapshot.get("mission", {}).get("id") != saved_mission_id:
                    raise AssertionError(
                        "Mission state did not persist across browser reload. "
                        f"before={saved_mission_id}, after={reloaded_snapshot.get('mission', {}).get('id')}"
                    )
                page.evaluate("window.sirenZeroQACommand(JSON.stringify({action:'continue_game'}));")
                wait_for_state(page, 
                    "() => { try { return JSON.parse(window.sirenZeroQASnapshot || '{}').game_active === true; } catch { return false; } }",
                    timeout=args.timeout * 1000,
                )
                page.evaluate("window.sirenZeroQASnapshotRequest();")
                page.wait_for_timeout(150)
                restored_snapshot = page.evaluate("JSON.parse(window.sirenZeroQASnapshot)")
                restored_position = restored_snapshot.get("player", {}).get("position", [])
                restored_position_delta = (
                    sum(abs(float(a) - float(b)) for a, b in zip(saved_position, restored_position))
                    if len(saved_position) == 3 and len(restored_position) == 3 else 999.0
                )
                if restored_position_delta > 0.05:
                    raise AssertionError(
                        "Saved player position did not restore after browser reload. "
                        f"saved={saved_position}, restored={restored_position}"
                    )
                page.evaluate("window.sirenZeroQACommand(JSON.stringify({action:'simulate_game_over'}));")
                wait_for_state(page, "() => { try { return JSON.parse(window.sirenZeroQASnapshot || '{}').restart_rect?.length === 4; } catch { return false; } }", timeout=args.timeout * 1000)
                page.wait_for_function("document.pointerLockElement === null", timeout=args.timeout * 1000)
                page.wait_for_timeout(500)
                page.evaluate("window.sirenZeroQASnapshotRequest();")
                restart_rect = page.evaluate("JSON.parse(window.sirenZeroQASnapshot).restart_rect")
                canvas_box = page.locator("canvas").bounding_box()
                if not canvas_box:
                    raise AssertionError("Game canvas missing during restart")
                rx, ry, rw, rh = restart_rect
                restart_x = canvas_box["x"] + (rx + rw / 2) * canvas_box["width"]
                restart_y = canvas_box["y"] + (ry + rh / 2) * canvas_box["height"]
                page.mouse.move(restart_x, restart_y)
                page.wait_for_timeout(150)
                page.mouse.click(restart_x, restart_y)
                wait_for_state(page, "() => { try { const s = JSON.parse(window.sirenZeroQASnapshot || '{}'); return s.game_active === true && s.player?.active === true && s.player.health > 0 && s.restart_rect?.length === 0; } catch { return false; } }", timeout=args.timeout * 1000)
                restarted = page.evaluate("JSON.parse(window.sirenZeroQASnapshot)")
                restart_delta = sum(abs(float(a) - float(b)) for a, b in zip(saved_position, restarted["player"]["position"]))
                if restart_delta > 0.1:
                    raise AssertionError(f"Restart did not restore checkpoint: {restarted}")
                wait_for_state(page, "() => { try { window.sirenZeroQASnapshotRequest(); return JSON.parse(window.sirenZeroQASnapshot).player?.grounded === true; } catch { return false; } }", timeout=args.timeout * 1000)
                jump_before = page.evaluate("JSON.parse(window.sirenZeroQASnapshot).player.jump_count")
                page.keyboard.press("Space")
                wait_for_state(page, f"() => {{ try {{ window.sirenZeroQASnapshotRequest(); return JSON.parse(window.sirenZeroQASnapshot).player.jump_count > {jump_before}; }} catch {{ return false; }} }}", timeout=args.timeout * 1000)
                initial_yaw = restarted.get("camera", {}).get("yaw", 0.0)
                page.keyboard.down("ArrowRight")
                page.wait_for_timeout(800)
                page.keyboard.up("ArrowRight")
                page.evaluate("window.sirenZeroQASnapshotRequest();")
                page.wait_for_timeout(150)
                turned = page.evaluate("JSON.parse(window.sirenZeroQASnapshot)")
                yaw_delta = abs(float(turned.get("camera", {}).get("yaw", 0.0)) - float(initial_yaw))
                if yaw_delta < 0.25:
                    raise AssertionError(f"Keyboard camera rotation failed: {turned}")
                page.evaluate("window.sirenZeroQACommand(JSON.stringify({action:'checkpoint', name:'market_aisle'}));")
                page.wait_for_timeout(350)
                page.keyboard.press("e")
                wait_for_state(page, "() => { try { return JSON.parse(window.sirenZeroQASnapshot || '{}').world_flags?.market_food_searched === true; } catch { return false; } }", timeout=args.timeout * 1000)
                searched = page.evaluate("JSON.parse(window.sirenZeroQASnapshot)")
                food_count = searched.get("inventory", {}).get("food", 0)
                page.keyboard.press("e")
                page.wait_for_timeout(700)
                page.evaluate("window.sirenZeroQASnapshotRequest();")
                repeated = page.evaluate("JSON.parse(window.sirenZeroQASnapshot)")
                if food_count != 2 or repeated.get("inventory", {}).get("food", 0) != food_count:
                    raise AssertionError(f"Market shelf rewards incorrect: {repeated}")
                page.screenshot(path=str(EVIDENCE_DIR / f"{prefix}_market_search.png"), full_page=True)
                gameplay_result = {
                    "tested": True,
                    "keyboard_jump": True,
                    "market_search_and_depletion": True,
                    "camera_turn_delta": round(yaw_delta, 4),
                    "restart_button_restores_checkpoint": True,
                    "game_active": after.get("game_active"),
                    "player_active": after.get("player", {}).get("active"),
                    "movement_delta": round(movement_delta, 4),
                    "save_exists_after_save": True,
                    "save_persisted_after_browser_reload": True,
                    "continue_after_reload": restored_snapshot.get("game_active", False),
                    "restored_position_delta": round(restored_position_delta, 5),
                    "mission_id": saved_mission_id,
                }
                page.screenshot(path=str(EVIDENCE_DIR / f"{prefix}_desktop_restored_after_reload.png"), full_page=True)

            # Release the desktop WebGL context before starting the mobile run.
            page.context.close()

            # A second context checks responsive canvas startup at a touch-device viewport.
            mobile_context = browser.new_context(
                viewport={"width": 390, "height": 844},
                device_scale_factor=1,
                is_mobile=True,
                has_touch=True,
                user_agent="Mozilla/5.0 (Linux; Android 13; Pixel 7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.0.0 Mobile Safari/537.36",
            )
            mobile_page = mobile_context.new_page()
            mobile_page.on("pageerror", lambda exc: errors.append(f"mobile pageerror: {exc}"))
            mobile_page.on("console", lambda msg: errors.append(f"mobile console error: {msg.text}") if msg.type == "error" else None)
            mobile_page.goto(url, wait_until="load", timeout=args.timeout * 1000)
            mobile_page.wait_for_selector("canvas", timeout=args.timeout * 1000)
            wait_for_state(mobile_page, 
                "() => { const c = document.querySelector('canvas'); return !!c && c.width > 0 && c.height > 0; }",
                timeout=args.timeout * 1000,
            )
            mobile_page.wait_for_timeout(2500)
            if args.gameplay:
                wait_for_state(mobile_page, "() => window.sirenZeroQABridgeReady === true", timeout=args.timeout * 1000)
                mobile_page.evaluate("window.sirenZeroQACommand(JSON.stringify({action:'start_new_game'}));")
                wait_for_state(mobile_page, 
                    "() => { try { return JSON.parse(window.sirenZeroQASnapshot || '{}').game_active === true; } catch { return false; } }",
                    timeout=args.timeout * 1000,
                )
                mobile_before = mobile_page.evaluate("JSON.parse(window.sirenZeroQASnapshot)")
                layout = mobile_before.get("touch_layout", {})
                if not layout.get("enabled"):
                    raise AssertionError(f"Touch controls were not enabled: {mobile_before}")
                mobile_box = mobile_page.locator("canvas").first.bounding_box()
                if not mobile_box:
                    raise AssertionError("Mobile canvas has no bounds.")
                center = layout["stick_center"]
                stick_x = mobile_box["x"] + center[0] * mobile_box["width"]
                stick_y = mobile_box["y"] + center[1] * mobile_box["height"]
                mobile_cdp = mobile_context.new_cdp_session(mobile_page)
                # The virtual joystick is anchored at the bottom-left in a 390x844 viewport.
                mobile_cdp.send("Input.dispatchTouchEvent", {"type": "touchStart", "touchPoints": [{"x": stick_x, "y": stick_y, "id": 7}]})
                mobile_cdp.send("Input.dispatchTouchEvent", {"type": "touchMove", "touchPoints": [{"x": stick_x, "y": stick_y - mobile_box["height"] * 0.035, "id": 7}]})
                mobile_page.wait_for_timeout(900)
                mobile_cdp.send("Input.dispatchTouchEvent", {"type": "touchEnd", "touchPoints": []})
                mobile_page.wait_for_timeout(450)
                mobile_page.evaluate("window.sirenZeroQASnapshotRequest();")
                mobile_page.wait_for_timeout(150)
                mobile_after_move = mobile_page.evaluate("JSON.parse(window.sirenZeroQASnapshot)")
                mobile_before_position = mobile_before["player"]["position"]
                mobile_after_position = mobile_after_move["player"]["position"]
                mobile_movement_delta = sum(abs(float(a) - float(b)) for a, b in zip(mobile_before_position, mobile_after_position))
                if mobile_movement_delta <= 0.08:
                    raise AssertionError(f"Mobile joystick touch did not move the player. before={mobile_before_position} after={mobile_after_position}")

                # Right-half drag looks around; this is separate from the action-button strip.
                yaw_before = float(mobile_after_move.get("camera", {}).get("yaw", 0.0))
                mobile_cdp.send("Input.dispatchTouchEvent", {"type": "touchStart", "touchPoints": [{"x": mobile_box["x"] + mobile_box["width"] * 0.70, "y": mobile_box["y"] + mobile_box["height"] * 0.45, "id": 8}]})
                mobile_cdp.send("Input.dispatchTouchEvent", {"type": "touchMove", "touchPoints": [{"x": mobile_box["x"] + mobile_box["width"] * 0.80, "y": mobile_box["y"] + mobile_box["height"] * 0.45, "id": 8}]})
                mobile_page.wait_for_timeout(250)
                mobile_cdp.send("Input.dispatchTouchEvent", {"type": "touchEnd", "touchPoints": []})
                mobile_page.wait_for_timeout(250)
                mobile_page.evaluate("window.sirenZeroQASnapshotRequest();")
                mobile_page.wait_for_timeout(150)
                mobile_after_look = mobile_page.evaluate("JSON.parse(window.sirenZeroQASnapshot)")
                gameplay_result["mobile_render_metrics"] = mobile_after_look.get("performance", {})
                yaw_after = float(mobile_after_look.get("camera", {}).get("yaw", 0.0))
                camera_delta = abs(yaw_after - yaw_before)
                if camera_delta <= 0.0005:
                    raise AssertionError(f"Mobile right-side drag did not rotate camera. yaw_before={yaw_before}, yaw_after={yaw_after}")
                wait_for_state(mobile_page, "() => { try { window.sirenZeroQASnapshotRequest(); return JSON.parse(window.sirenZeroQASnapshot).player?.grounded === true; } catch { return false; } }", timeout=args.timeout * 1000)
                mobile_snapshot = mobile_page.evaluate("JSON.parse(window.sirenZeroQASnapshot)")
                mobile_jumps = mobile_snapshot["player"]["jump_count"]
                jx, jy = mobile_snapshot["touch_layout"]["jump_center"]
                mobile_page.touchscreen.tap(mobile_box["x"] + jx * mobile_box["width"], mobile_box["y"] + jy * mobile_box["height"])
                wait_for_state(mobile_page, f"() => {{ try {{ window.sirenZeroQASnapshotRequest(); return JSON.parse(window.sirenZeroQASnapshot).player.jump_count > {mobile_jumps}; }} catch {{ return false; }} }}", timeout=args.timeout * 1000)
                gameplay_result["mobile_jump"] = True
                gameplay_result["mobile_joystick_movement_delta"] = round(mobile_movement_delta, 4)
                gameplay_result["mobile_camera_yaw_delta"] = round(camera_delta, 5)
            mobile_canvas = mobile_page.locator("canvas").first.bounding_box()
            if not mobile_canvas or mobile_canvas["width"] < 280 or mobile_canvas["height"] < 400:
                raise AssertionError(f"Mobile canvas dimensions are unexpectedly small: {mobile_canvas}")
            mobile_page.screenshot(path=str(EVIDENCE_DIR / f"{prefix}_mobile_gameplay.png" if args.gameplay else f"{prefix}_mobile_startup.png"), full_page=True)
            if args.gameplay:
                frame_cadence["mobile_emulated"] = sample_frame_cadence(mobile_page)
            mobile_context.close()

            result = {
                "url": url,
                "web_directory": str(web_dir),
                "desktop_canvas": canvas_box,
                "mobile_canvas": mobile_canvas,
                "gameplay": gameplay_result,
                "browser_callback_cadence": frame_cadence,
                "elapsed_seconds": round(time.perf_counter() - started, 2),
                "browser": "Chromium / SwiftShader",
                "javascript_errors": errors,
                "coverage": "Desktop/mobile startup; in QA mode also tests fresh start, player movement via ordinary input events, save existence, and mobile gameplay launch. Does not prove complete quest, combat, touch gesture, or long-session behavior.",
            }
            (EVIDENCE_DIR / f"{prefix}_smoke.json").write_text(json.dumps(result, indent=2), encoding="utf-8")
            browser.close()
        if errors:
            print("BROWSER SMOKE FAILED: JavaScript errors detected:")
            for error in errors:
                print(f" - {error}")
            return 1
        print(json.dumps(result, indent=2))
        if args.gameplay and not result.get("gameplay", {}).get("tested", False):
            raise AssertionError("Gameplay mode completed without a gameplay assertion result.")
        print("[PASS] Browser loaded the exported game canvas without JavaScript errors.")
        if args.gameplay:
            print("[PASS] QA bridge verified a fresh start, ordinary movement input, and save creation.")
        return 0
    except Exception as exc:
        print(f"BROWSER SMOKE FAILED: {exc}", file=sys.stderr)
        return 1
    finally:
        server.terminate()
        try:
            server.wait(timeout=5)
        except subprocess.TimeoutExpired:
            server.kill()


if __name__ == "__main__":
    raise SystemExit(main())
