import android.os.SystemClock;
import android.view.InputEvent;
import android.view.InputDevice;
import android.view.MotionEvent;
import java.lang.reflect.Method;

/**
 * Shell-only QA driver for the 1080x2340 S22 portrait layout.
 * Run with app_process via an authorized ADB connection and First Swing in front.
 */
public final class S22Touch {
    private final Object inputManager;
    private final Method inject;
    private long downTime = SystemClock.uptimeMillis();

    private S22Touch() throws Exception {
        Class<?> manager = Class.forName("android.hardware.input.InputManagerGlobal");
        inputManager = manager.getMethod("getInstance").invoke(null);
        inject = manager.getMethod("injectInputEvent", InputEvent.class, int.class);
    }

    public static void main(String[] args) throws Exception {
        S22Touch test = new S22Touch();
        if (args.length > 0 && ("portrait-crane".equals(args[0]) || "portrait-three-swings".equals(args[0])
                || "portrait-split-store".equals(args[0]))) {
            long travel = args.length > 1 ? Long.parseLong(args[1]) : 1190;
            long settle = args.length > 2 ? Long.parseLong(args[2]) : 270;
            test.stroke(728, 2080, 755, 2250, 100);
            SystemClock.sleep(1250);
            test.stroke(244, 2169, 146, 2169, travel);
            if ("portrait-split-store".equals(args[0])) {
                test.stroke(968, 2170, 968, 2060, 120);
                SystemClock.sleep(860);
            } else {
                SystemClock.sleep(settle);
            }
            test.stroke(728, 2080, 755, 2250, 100);
            if ("portrait-three-swings".equals(args[0])) {
                long returnTravel = args.length > 3 ? Long.parseLong(args[3]) : 1790;
                SystemClock.sleep(1250);
                test.stroke(244, 2169, 342, 2169, returnTravel);
                long finalSettle = args.length > 4 ? Long.parseLong(args[4]) : 3900;
                SystemClock.sleep(finalSettle);
                test.stroke(728, 2080, 755, 2250, 100);
            }
            return;
        }
        if (args.length == 1 && "portrait-camera".equals(args[0])) {
            test.stroke(540, 1050, 715, 1110, 120);
            return;
        }
        if (args.length == 1 && "portrait-hoist".equals(args[0])) {
            test.stroke(968, 2170, 968, 2060, 120);
            return;
        }
        if (args.length > 0 && ("landscape-crane".equals(args[0]) || "landscape-forge".equals(args[0]))) {
            long travel = args.length > 1 ? Long.parseLong(args[1]) : 1190;
            long settle = args.length > 2 ? Long.parseLong(args[2]) : 270;
            test.stroke(1460, 670, 1487, 840, 100);
            SystemClock.sleep(1250);
            test.stroke(244, 915, 146, 915, travel);
            if ("landscape-forge".equals(args[0])) {
                test.stroke(2240, 930, 2240, 820, 120);
                settle = 860;
            }
            SystemClock.sleep(settle);
            test.stroke(1460, 670, 1487, 840, 100);
            return;
        }
        if (args.length == 1 && "landscape-hoist-swing".equals(args[0])) {
            test.stroke(2240, 930, 2240, 820, 120);
            SystemClock.sleep(860);
            test.stroke(1460, 670, 1487, 840, 100);
            return;
        }
        if (args.length == 1 && args[0].startsWith("landscape-")) {
            test.landscape(args[0]);
            return;
        }
        test.send(MotionEvent.ACTION_DOWN, 910, 2095);
        test.send(MotionEvent.ACTION_MOVE, 910, 2240);
        SystemClock.sleep(1000);
        if (args.length == 1 && "background".equals(args[0])) {
            Process home = new ProcessBuilder("/system/bin/input", "keyevent", "KEYCODE_HOME").start();
            if (home.waitFor() != 0) throw new IllegalStateException("Home input failed");
            test.send(MotionEvent.ACTION_CANCEL, 910, 2240);
            return;
        }
        test.send(MotionEvent.ACTION_POINTER_DOWN | 1 << MotionEvent.ACTION_POINTER_INDEX_SHIFT, 910, 2240, 150, 2145);
        test.send(MotionEvent.ACTION_MOVE, 910, 2240, 210, 2132);
        SystemClock.sleep(430);
        test.send(MotionEvent.ACTION_POINTER_UP | 1 << MotionEvent.ACTION_POINTER_INDEX_SHIFT, 910, 2240, 210, 2132);
        System.out.println("Drive released with Swing held");
        SystemClock.sleep(2600);
        test.send(MotionEvent.ACTION_UP, 910, 2240);
        System.out.println("Swing released");
    }

    private void stroke(float x, float y, float targetX, float targetY, long hold) throws Exception {
        downTime = SystemClock.uptimeMillis();
        send(MotionEvent.ACTION_DOWN, x, y);
        SystemClock.sleep(45);
        send(MotionEvent.ACTION_MOVE, targetX, targetY);
        SystemClock.sleep(hold);
        send(MotionEvent.ACTION_UP, targetX, targetY);
    }

    private void landscape(String mode) throws Exception {
        if ("landscape-world-pinch".equals(mode)) {
            downTime = SystemClock.uptimeMillis();
            send(MotionEvent.ACTION_DOWN, 1280, 610);
            send(MotionEvent.ACTION_MOVE, 1306, 625);
            send(MotionEvent.ACTION_POINTER_DOWN | 1 << MotionEvent.ACTION_POINTER_INDEX_SHIFT, 1306, 625, 1550, 645);
            send(MotionEvent.ACTION_MOVE, 1270, 620, 1670, 655);
            SystemClock.sleep(125);
            send(MotionEvent.ACTION_POINTER_UP | 1 << MotionEvent.ACTION_POINTER_INDEX_SHIFT, 1270, 620, 1670, 655);
            send(MotionEvent.ACTION_UP, 1270, 620);
        } else if ("landscape-reset".equals(mode)) {
            for (int i = 0; i < 2; i++) {
                send(MotionEvent.ACTION_DOWN, 1620, 205);
                SystemClock.sleep(45);
                send(MotionEvent.ACTION_UP, 1620, 205);
                SystemClock.sleep(85);
            }
        } else if ("landscape-camera".equals(mode)) {
            send(MotionEvent.ACTION_DOWN, 185, 1000);
            send(MotionEvent.ACTION_MOVE, 264, 956);
            send(MotionEvent.ACTION_POINTER_DOWN | 1 << MotionEvent.ACTION_POINTER_INDEX_SHIFT, 264, 956, 680, 720);
            send(MotionEvent.ACTION_MOVE, 310, 967, 840, 690);
            SystemClock.sleep(90);
            send(MotionEvent.ACTION_MOVE, 368, 961, 1080, 676);
            SystemClock.sleep(100);
            send(MotionEvent.ACTION_POINTER_UP | 1 << MotionEvent.ACTION_POINTER_INDEX_SHIFT, 368, 961, 1080, 676);
            send(MotionEvent.ACTION_MOVE, 1200, 712);
            send(MotionEvent.ACTION_UP, 1200, 712);
        } else if ("landscape-cancel".equals(mode)) {
            send(MotionEvent.ACTION_DOWN, 1300, 580);
            send(MotionEvent.ACTION_MOVE, 1710, 580);
            send(MotionEvent.ACTION_CANCEL, 1710, 580);
        } else {
            throw new IllegalArgumentException(mode);
        }
    }

    private void send(int action, float... positions) throws Exception {
        int pointers = positions.length / 2;
        MotionEvent.PointerProperties[] properties = new MotionEvent.PointerProperties[pointers];
        MotionEvent.PointerCoords[] coords = new MotionEvent.PointerCoords[pointers];
        for (int index = 0; index < pointers; index++) {
            properties[index] = new MotionEvent.PointerProperties();
            properties[index].id = index;
            properties[index].toolType = MotionEvent.TOOL_TYPE_FINGER;
            coords[index] = new MotionEvent.PointerCoords();
            coords[index].x = positions[index * 2];
            coords[index].y = positions[index * 2 + 1];
            coords[index].pressure = 1;
            coords[index].size = 1;
        }
        MotionEvent event = MotionEvent.obtain(
            downTime, SystemClock.uptimeMillis(), action, pointers, properties, coords,
            0, 0, 1, 1, 0, 0, InputDevice.SOURCE_TOUCHSCREEN, 0);
        try {
            if (Boolean.FALSE.equals(inject.invoke(inputManager, event, 2))) {
                throw new IllegalStateException("Android rejected touch action " + action);
            }
        } finally {
            event.recycle();
        }
    }
}
