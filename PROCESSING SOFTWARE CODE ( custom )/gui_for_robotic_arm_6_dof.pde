import processing.serial.*;
import java.util.ArrayList;
import processing.data.Table;
import processing.data.TableRow;
import java.io.File;

Serial myPort;
Slider[] sliders = new Slider[6];
String[] labels = { "Base", "Forearm", "Arm", "Wrist Yaw", "Wrist Pitch", "Claw" };

ArrayList<int[]> savedPositions = new ArrayList<>();
boolean isPlaying = false;
int playbackIndex = 0;
int playbackInterval = 500; // Base interval, modified by speed slider
int lastPlaybackTime = 0;

String exportFileName;
String importFileName;

// Array to keep track of current servo positions for smooth movement
int[] currentPositions = {90, 90, 90, 90, 90, 90}; 

Slider speedSlider;  // Speed control slider

void setup() {
  size(500, 450);
  println(Serial.list());
  myPort = new Serial(this, Serial.list()[0], 9600); // Change serial port index accordingly

  int y = 100;
  for (int i = 0; i < 6; i++) {
    sliders[i] = new Slider(150, y, 250, 25, 0, 180, 90, i + 1);
    y += 45;
  }

  // Speed slider placed at top
  speedSlider = new Slider(150, 40, 250, 25, 1, 50, 20, 0); // idx=0 means no servo control

  textSize(20);
  textAlign(LEFT, CENTER);
}

void draw() {
  background(240);

  fill(0);
  text("Robotic Arm Controller", 20, 30);

  // Draw speed slider label and slider
  text("Speed (1=Slow, 50=Fast)", 20, speedSlider.y + speedSlider.h / 2);
  speedSlider.draw();

  // Draw sliders and labels
  for (int i = 0; i < sliders.length; i++) {
    fill(0);
    text(labels[i], 20, sliders[i].y + sliders[i].h / 2);
    sliders[i].draw();
  }

  // Draw buttons
  drawButton(20, 400, 90, 30, "Save");
  drawButton(120, 400, 90, 30, isPlaying ? "Pause" : "Play");
  drawButton(220, 400, 90, 30, "Reset");
  drawButton(320, 400, 90, 30, "Export");
  drawButton(420, 400, 90, 30, "Import");

  // Playback logic with smooth interpolation
  if (isPlaying && savedPositions.size() > 0) {
    if (millis() - lastPlaybackTime > playbackInterval) {
      if (playbackIndex >= savedPositions.size()) {
        playbackIndex = 0; // Loop playback
      }
      int[] pos = savedPositions.get(playbackIndex);
      for (int i = 0; i < pos.length; i++) {
        smoothMoveServo(i + 1, currentPositions[i], pos[i]);
        sliders[i].setValue(pos[i]);
        currentPositions[i] = pos[i];
      }
      playbackIndex++;
      lastPlaybackTime = millis();
    }
  }
}

void mousePressed() {
  // Check if buttons pressed
  if (buttonHit(20, 400, 90, 30)) {
    saveCurrentPosition();
  } else if (buttonHit(120, 400, 90, 30)) {
    if (isPlaying) stopPlayback();
    else startPlayback();
  } else if (buttonHit(220, 400, 90, 30)) {
    resetPositions();
  } else if (buttonHit(320, 400, 90, 30)) {
    exportPositions();
  } else if (buttonHit(420, 400, 90, 30)) {
    importPositions();
  }

  // Pass mouse press to sliders and speedSlider
  for (Slider s : sliders) {
    s.mousePressed();
  }
  speedSlider.mousePressed();
}

void mouseReleased() {
  for (Slider s : sliders) {
    s.mouseReleased();
  }
  speedSlider.mouseReleased();
}

void mouseDragged() {
  for (Slider s : sliders) {
    s.mouseDragged();
  }
  speedSlider.mouseDragged();
}

void saveCurrentPosition() {
  int[] pos = new int[6];
  for (int i = 0; i < sliders.length; i++) {
    pos[i] = sliders[i].getValue();
  }
  savedPositions.add(pos);
  println("Position saved: " + java.util.Arrays.toString(pos));
}

void startPlayback() {
  if (savedPositions.size() == 0) {
    println("No positions saved!");
    return;
  }
  isPlaying = true;
  playbackIndex = 0;
  lastPlaybackTime = millis();
}

void stopPlayback() {
  isPlaying = false;
}

void resetPositions() {
  stopPlayback();
  savedPositions.clear();
  println("Saved positions cleared.");
}

void exportPositions() {
  if (savedPositions.size() == 0) {
    println("No positions to export.");
    return;
  }
  selectOutput("Select file to save positions", "exportFileSelected");
}

void exportFileSelected(File selection) {
  if (selection == null) {
    println("Export cancelled.");
    return;
  }
  exportFileName = selection.getAbsolutePath();
  Table table = new Table();
  for (int[] pos : savedPositions) {
    TableRow row = table.addRow();
    for (int i = 0; i < pos.length; i++) {
      row.setInt("servo" + i, pos[i]);
    }
  }
  saveTable(table, exportFileName);
  println("Positions exported to " + exportFileName);
}

void importPositions() {
  selectInput("Select file to import positions", "importFileSelected");
}

void importFileSelected(File selection) {
  if (selection == null) {
    println("Import cancelled.");
    return;
  }
  importFileName = selection.getAbsolutePath();
  Table table = loadTable(importFileName, "header, csv");
  if (table == null) {
    println("Failed to load file: " + importFileName);
    return;
  }
  savedPositions.clear();
  for (TableRow row : table.rows()) {
    int[] pos = new int[6];
    for (int i = 0; i < 6; i++) {
      pos[i] = row.getInt("servo" + i);
    }
    savedPositions.add(pos);
  }
  println("Imported " + savedPositions.size() + " positions.");
}

void sendServo(int idx, int val) {
  String cmd = idx + " " + val + "\n";
  myPort.write(cmd);
  currentPositions[idx - 1] = val; // update current known position
}

void smoothMoveServo(int servoIndex, int currentAngle, int targetAngle) {
  if (currentAngle == targetAngle) return;
  int step = (targetAngle > currentAngle) ? 1 : -1;
  int speed = speedSlider.getValue();  // Speed: higher means faster

  for (int angle = currentAngle; angle != targetAngle; angle += step) {
    sendServo(servoIndex, angle);
    delay(51 - speed);  // smaller delay = faster speed; prevent delay=0
  }
  sendServo(servoIndex, targetAngle);
}

void drawButton(int x, int y, int w, int h, String label) {
  fill(180);
  rect(x, y, w, h, 8);
  fill(0);
  textAlign(CENTER, CENTER);
  text(label, x + w / 2, y + h / 2);
}

boolean buttonHit(int x, int y, int w, int h) {
  return mouseX > x && mouseX < x + w && mouseY > y && mouseY < y + h;
}

// --- Slider Class ---
class Slider {
  int x, y, w, h, minV, maxV, val, idx;
  boolean dragging = false;
  boolean over = false;

  Slider(int xx, int yy, int ww, int hh, int minv, int maxv, int vv, int ii) {
    x = xx;
    y = yy;
    w = ww;
    h = hh;
    minV = minv;
    maxV = maxv;
    val = vv;
    idx = ii;
  }

  void draw() {
    over = (mouseX > x && mouseX < x + w && mouseY > y && mouseY < y + h);
    fill(dragging || over ? color(130, 180, 255) : color(220));
    rect(x, y, w, h, 6);
    int sx = int(map(val, minV, maxV, x, x + w));
    fill(50);
    ellipse(sx, y + h / 2, h, h);
    fill(0);
    textAlign(LEFT, CENTER);
    text(val + "°", x + w + 15, y + h / 2);
    if (dragging && idx != 0) { // Ignore speed slider for sendServo here to avoid flooding
      val = constrain(int(map(mouseX, x, x + w, minV, maxV)), minV, maxV);
      smoothMoveServo(idx, currentPositions[idx - 1], val); // Smooth movement on manual drag
    } else if (dragging && idx == 0) { // for speed slider, just update val only
      val = constrain(int(map(mouseX, x, x + w, minV, maxV)), minV, maxV);
    }
  }

  void mousePressed() {
    if (over)
      dragging = true;
  }

  void mouseReleased() {
    dragging = false;
  }

  void mouseDragged() {
    if (dragging) {
      if (idx != 0) {
        val = constrain(int(map(mouseX, x, x + w, minV, maxV)), minV, maxV);
        smoothMoveServo(idx, currentPositions[idx - 1], val);
      } else {
        val = constrain(int(map(mouseX, x, x + w, minV, maxV)), minV, maxV);
      }
    }
  }

  int getValue() {
    return val;
  }

  void setValue(int v) {
    val = constrain(v, minV, maxV);
  }
}
