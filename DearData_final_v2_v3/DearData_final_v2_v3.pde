import processing.sound.*;

Table soundTable;
int displayLimit = 5;
float fadeMode = 0.0;
float currentAlpha = 255.0;

int hoveredIndex = -1;
int selectedIndex = -1;
int searchIndex = -1;
float[] hoverAmount;

// search box
String searchText = "";
String searchMessage = "";
boolean searchFocused = false;
float boxX = 20;
float boxY = 704;
float boxW = 170;
float boxH = 26;

// sound (synthesized fallback + optional real audio files)
SqrOsc horn1;
SqrOsc horn2;
TriOsc laughOsc;
SawOsc talkOsc;
WhiteNoise clickNoise;
SoundFile[] samples = new SoundFile[5];
boolean soundActive = false;
int soundType = 0;
int soundStart = 0;
float soundVol = 2.0;
float[] clickTimes = {0.0, 0.11, 0.19, 0.34, 0.41, 0.58, 0.66, 0.83};

void setup() {
  size(1100, 750);
  soundTable = loadTable("sound_dataa.csv", "header");
  hoverAmount = new float[soundTable.getRowCount()];

  // synth voices, all running silently until a planet is clicked
  horn1 = new SqrOsc(this);
  horn2 = new SqrOsc(this);
  laughOsc = new TriOsc(this);
  talkOsc = new SawOsc(this);
  clickNoise = new WhiteNoise(this);
  horn1.play();
  horn2.play();
  laughOsc.play();
  talkOsc.play();
  clickNoise.play();
  horn1.amp(0);
  horn2.amp(0);
  laughOsc.amp(0);
  talkOsc.amp(0);
  clickNoise.amp(0);

  // optional real recordings in the data folder (wav or mp3)
  samples[1] = loadSample("car_horn");
  samples[2] = loadSample("laughter");
  samples[3] = loadSample("keyboard_typing");
  samples[4] = loadSample("conversation");
}

SoundFile loadSample(String baseName) {
  String[] exts = {".wav", ".mp3"};
  for (int e = 0; e < exts.length; e++) {
    String fileName = baseName + exts[e];
    if (dataFile(fileName).exists()) {
      return new SoundFile(this, fileName);
    }
  }
  return null;
}

void draw() {
  background(8, 10, 18);
  updateSound();

  // stars
  fill(60, 70, 100);
  noStroke();
  for (int i = 0; i < 132; i++) {
    float starX = (i * 137.5) % width;
    float starY = (i * 93.3) % height;
    ellipse(starX, starY, (i % 3) + 1, (i % 3) + 1);
  }

  // time labels
  fill(160, 180, 220);
  textAlign(CENTER, CENTER);
  textSize(12);
  text("08:00", 120, 35);
  text("12:00", 480, 35);
  text("18:00", 1020, 35);

  // vertical grid
  stroke(30, 40, 70, 150);
  strokeWeight(1);
  for (float xPos = 120; xPos <= 1020; xPos += 90) {
    line(xPos, 50, xPos, 700);
  }

  // fade animation
  float targetAlpha = 255.0;
  if (fadeMode == 1.0) {
    targetAlpha = 30.0;
  }
  currentAlpha = currentAlpha + (targetAlpha - currentAlpha) * 0.1;

  int maxRows = displayLimit;
  if (maxRows > soundTable.getRowCount()) {
    maxRows = soundTable.getRowCount();
  }
  if (selectedIndex >= maxRows) {
    selectedIndex = -1;
    stopSound();
  }

  // which planet is the searched number (only if it is already launched)
  searchIndex = -1;
  if (searchText.length() > 0) {
    int n = int(searchText);
    if (n >= 1 && n <= maxRows) {
      searchIndex = n - 1;
    }
  }

  // which planet is the mouse over (topmost = highest index)
  hoveredIndex = -1;
  for (int i = maxRows - 1; i >= 0; i--) {
    TableRow row = soundTable.getRow(i);
    float px = getPlanetX(row);
    float py = getPlanetY(row);
    float ps = getPlanetSize(row);
    if (dist(mouseX, mouseY, px, py) < ps / 2.0 + 6.0) {
      hoveredIndex = i;
      break;
    }
  }
  if (hoveredIndex != -1) {
    cursor(HAND);
  } else if (overSearchBox()) {
    cursor(TEXT);
  } else {
    cursor(ARROW);
  }

  // ease hover animation
  for (int i = 0; i < hoverAmount.length; i++) {
    float target = 0.0;
    if (i == hoveredIndex) {
      target = 1.0;
    }
    hoverAmount[i] = hoverAmount[i] + (target - hoverAmount[i]) * 0.2;
  }

  // day lines and labels first, so they are always behind the planets
  boolean[] dayShown = new boolean[32];
  for (int i = 0; i < maxRows; i++) {
    int d = int(soundTable.getRow(i).getFloat("day"));
    if (d >= 0 && d < 32) {
      dayShown[d] = true;
    }
  }
  for (int d = 1; d < 32; d++) {
    if (dayShown[d]) {
      float y = 70.0 + ((d - 1.0) * 40.0);

      fill(180, 200, 230);
      noStroke();
      textSize(11);
      textAlign(RIGHT, CENTER);
      text("Day " + d, 80, y);

      stroke(45, 60, 100, 150);
      strokeWeight(1);
      line(110, y, 1030, y);
    }
  }

  // planets: searched, selected and hovered ones are drawn last so they sit on top
  for (int i = 0; i < maxRows; i++) {
    if (i != hoveredIndex && i != selectedIndex && i != searchIndex) {
      drawPlanet(i);
    }
  }
  if (searchIndex != -1 && searchIndex != selectedIndex && searchIndex != hoveredIndex) {
    drawPlanet(searchIndex);
  }
  if (selectedIndex != -1 && selectedIndex != hoveredIndex) {
    drawPlanet(selectedIndex);
  }
  if (hoveredIndex != -1) {
    drawPlanet(hoveredIndex);
  }

  if (selectedIndex != -1) {
    drawInfoCard(selectedIndex);
  }

  drawSearchBox();

  // instructions
  fill(140, 160, 200);
  noStroke();
  textSize(11);
  textAlign(CENTER, CENTER);
  text("Click a planet for details and sound | Click empty space or SPACE to launch | 'f' toggles fade (" + maxRows + " / " + soundTable.getRowCount() + " sectors)", 660, 738);
}

// ---------- helpers ----------

float getPlanetX(TableRow row) {
  float totalHours = (row.getFloat("hour") - 8.0) + (row.getFloat("minute") / 60.0);
  return 120.0 + (totalHours * 90.0);
}

float getPlanetY(TableRow row) {
  return 70.0 + ((row.getFloat("day") - 1.0) * 40.0);
}

float getPlanetSize(TableRow row) {
  return row.getFloat("volume") * 4.0 + 5.0;
}

color getCategoryColor(float soundCategory) {
  if (soundCategory == 1.0) return color(255, 90, 70);
  if (soundCategory == 2.0) return color(255, 220, 80);
  if (soundCategory == 3.0) return color(100, 190, 255);
  if (soundCategory == 4.0) return color(210, 120, 255);
  return color(200, 200, 200);
}

boolean overSearchBox() {
  return mouseX >= boxX && mouseX <= boxX + boxW && mouseY >= boxY && mouseY <= boxY + boxH;
}

// ---------- drawing a single planet ----------

void drawPlanet(int i) {
  TableRow row = soundTable.getRow(i);

  float distress = row.getFloat("distress");
  color c = getCategoryColor(row.getFloat("category"));

  float x = getPlanetX(row);
  float y = getPlanetY(row);
  float h = hoverAmount[i];
  boolean isSelected = (i == selectedIndex);
  boolean isSearched = (i == searchIndex);

  float alpha = 255.0;
  if (i < displayLimit - 5) {
    alpha = currentAlpha;
  }
  alpha = lerp(alpha, 255.0, h);
  if (isSelected || isSearched) {
    alpha = 255.0;
  }

  float planetSize = getPlanetSize(row) * (1.0 + 0.4 * h);

  // outer glow
  fill(c, alpha * (0.2 + 0.15 * h));
  noStroke();
  ellipse(x, y, planetSize + 14 + 12 * h, planetSize + 14 + 12 * h);

  // pulsing ring on hover
  if (h > 0.02) {
    noFill();
    stroke(c, alpha * 0.8 * h);
    strokeWeight(1.5);
    float pulse = 8 + 4 * sin(frameCount * 0.15);
    ellipse(x, y, planetSize + 14 + pulse, planetSize + 14 + pulse);
  }

  // selection ring
  if (isSelected) {
    noFill();
    stroke(255, 230);
    strokeWeight(1.5);
    ellipse(x, y, planetSize + 22, planetSize + 22);
  }

  // search locator rings (big and pulsing, so a hidden planet is easy to spot)
  if (isSearched) {
    noFill();
    float p = 30 + 8 * sin(frameCount * 0.2);
    stroke(255, 255);
    strokeWeight(2);
    ellipse(x, y, planetSize + p, planetSize + p);
    stroke(c, 160);
    strokeWeight(1.5);
    ellipse(x, y, planetSize + p + 14, planetSize + p + 14);
  }

  // planet body
  fill(c, alpha);
  stroke(255, alpha * 0.9);
  strokeWeight(distress * 0.6);
  ellipse(x, y, planetSize, planetSize);

  fill(255, alpha * 0.4);
  noStroke();
  ellipse(x - 2, y - 2, planetSize * 0.3, planetSize * 0.3);

  // number label
  fill(220, 230, 255, alpha);
  if (isSearched) {
    textSize(11);
  } else {
    textSize(8);
  }
  textAlign(CENTER, CENTER);
  text(i + 1, x, y - planetSize / 2 - 10);

  if (h > 0.5 && !isSelected) {
    fill(255, 255 * h);
    textSize(9);
    text("click me", x, y + planetSize / 2 + 12);
  }
}

// ---------- info card ----------

void drawInfoCard(int i) {
  TableRow row = soundTable.getRow(i);

  String soundName = row.getString("sound");
  int day = int(row.getFloat("day"));
  int hr = int(row.getFloat("hour"));
  int mn = int(row.getFloat("minute"));
  float volume = row.getFloat("volume");
  float distress = row.getFloat("distress");
  color c = getCategoryColor(row.getFloat("category"));

  float px = getPlanetX(row);
  float py = getPlanetY(row);
  float ps = getPlanetSize(row) * 1.4;

  float w = 250;
  float h = 112;

  float cx = px + ps / 2 + 20;
  if (cx + w > width - 10) {
    cx = px - ps / 2 - 20 - w;
  }
  float cy = constrain(py - h / 2, 50, height - h - 45);

  stroke(c, 180);
  strokeWeight(1);
  if (cx > px) {
    line(px + ps / 2, py, cx, constrain(py, cy + 10, cy + h - 10));
  } else {
    line(px - ps / 2, py, cx + w, constrain(py, cy + 10, cy + h - 10));
  }

  fill(14, 18, 32, 240);
  stroke(c);
  strokeWeight(1.5);
  rect(cx, cy, w, h, 8);

  fill(c);
  noStroke();
  textAlign(LEFT, TOP);
  textSize(15);
  text(soundName, cx + 14, cy + 12);

  fill(180, 200, 230);
  textSize(11);
  text("Planet " + (i + 1) + "  |  Day " + day + "  |  " + nf(hr, 2) + ":" + nf(mn, 2), cx + 14, cy + 36);

  fill(140, 160, 200);
  text("Volume", cx + 14, cy + 60);
  drawBar(cx + 80, cy + 63, volume, 4, c);

  fill(140, 160, 200);
  text("Distress", cx + 14, cy + 84);
  drawBar(cx + 80, cy + 87, distress, 5, c);

  textAlign(CENTER, CENTER);
}

void drawBar(float bx, float by, float value, float maxValue, color c) {
  float segW = 24;
  for (int s = 0; s < maxValue; s++) {
    if (s < value) {
      fill(c);
    } else {
      fill(40, 50, 80);
    }
    noStroke();
    rect(bx + s * (segW + 3), by - 5, segW, 10, 3);
  }
}

// ---------- search box ----------

void drawSearchBox() {
  fill(14, 18, 32, 230);
  if (searchFocused) {
    stroke(160, 190, 255);
  } else {
    stroke(60, 75, 110);
  }
  strokeWeight(1.2);
  rect(boxX, boxY, boxW, boxH, 6);

  noStroke();
  textAlign(LEFT, CENTER);
  textSize(12);
  if (searchText.length() == 0 && !searchFocused) {
    fill(100, 115, 150);
    text("Find planet number...", boxX + 10, boxY + boxH / 2);
  } else {
    String shown = searchText;
    if (searchFocused && (frameCount / 30) % 2 == 0) {
      shown = shown + "|";
    }
    fill(220, 230, 255);
    text("Planet # " + shown, boxX + 10, boxY + boxH / 2);
  }

  if (searchMessage.length() > 0) {
    fill(255, 150, 130);
    textSize(10);
    text(searchMessage, boxX, boxY - 10);
  }
  textAlign(CENTER, CENTER);
}

void submitSearch() {
  if (searchText.length() == 0) {
    return;
  }
  int n = int(searchText);
  int total = soundTable.getRowCount();
  if (n < 1 || n > total) {
    searchMessage = "Pick a number from 1 to " + total;
    return;
  }
  // reveal the planet if it has not been launched yet
  if (n > displayLimit) {
    displayLimit = min(total, ceil(n / 5.0) * 5);
  }
  selectedIndex = n - 1;
  startSound(n - 1);
  searchMessage = "";
}

// ---------- sound ----------

void startSound(int i) {
  stopSound();
  TableRow row = soundTable.getRow(i);
  int cat = int(row.getFloat("category"));
  soundVol = row.getFloat("volume");

  if (cat >= 1 && cat <= 4 && samples[cat] != null) {
    samples[cat].amp(map(soundVol, 1, 4, 0.3, 1.0));
    samples[cat].play();
  } else {
    soundType = cat;
    soundStart = millis();
    soundActive = true;
  }
}

void stopSound() {
  soundActive = false;
  horn1.amp(0);
  horn2.amp(0);
  laughOsc.amp(0);
  talkOsc.amp(0);
  clickNoise.amp(0);
  for (int k = 1; k < 5; k++) {
    if (samples[k] != null) {
      samples[k].stop();
    }
  }
}

void updateSound() {
  if (!soundActive) {
    return;
  }
  float t = (millis() - soundStart) / 1000.0;
  float a = 0.04 + soundVol * 0.05;

  if (soundType == 1) {
    // car horn: two harsh tones played together
    if (t < 0.8) {
      float env = constrain((0.8 - t) / 0.08, 0, 1) * constrain(t / 0.02, 0, 1);
      horn1.freq(440);
      horn2.freq(554);
      horn1.amp(a * 0.5 * env);
      horn2.amp(a * 0.5 * env);
    } else {
      stopSound();
    }
  } else if (soundType == 2) {
    // laughter: a run of "ha ha ha" bursts dropping in pitch
    if (t < 1.1) {
      int beat = int(t / 0.22);
      float phase = (t % 0.22) / 0.22;
      float env = 0;
      if (phase < 0.65) {
        env = sin(phase / 0.65 * PI);
      }
      laughOsc.freq(480 - beat * 38 + 20 * sin(t * 40));
      laughOsc.amp(a * 1.5 * env);
    } else {
      stopSound();
    }
  } else if (soundType == 3) {
    // keyboard typing: short bursts of noise
    if (t < 1.0) {
      boolean on = false;
      for (int k = 0; k < clickTimes.length; k++) {
        if (t >= clickTimes[k] && t < clickTimes[k] + 0.035) {
          on = true;
        }
      }
      if (on) {
        clickNoise.amp(a * 1.2);
      } else {
        clickNoise.amp(0);
      }
    } else {
      stopSound();
    }
  } else if (soundType == 4) {
    // overheard conversation: low murmuring syllables with pauses
    if (t < 1.8) {
      int syl = int(t / 0.16);
      float phase = (t % 0.16) / 0.16;
      boolean talking = (syl % 6 != 5);
      float env = 0;
      if (phase < 0.8) {
        env = sin(phase / 0.8 * PI);
      }
      talkOsc.freq(110 + ((syl * 53) % 70) + 15 * sin(t * 12));
      if (talking) {
        talkOsc.amp(a * 1.2 * env);
      } else {
        talkOsc.amp(0);
      }
    } else {
      stopSound();
    }
  } else {
    stopSound();
  }
}

// ---------- input ----------

void keyPressed() {
  // ESC leaves the search box instead of closing the sketch
  if (key == ESC && searchFocused) {
    key = 0;
    searchFocused = false;
    return;
  }

  if (searchFocused) {
    if (key >= '0' && key <= '9' && searchText.length() < 3) {
      searchText = searchText + key;
      searchMessage = "";
    } else if (key == BACKSPACE && searchText.length() > 0) {
      searchText = searchText.substring(0, searchText.length() - 1);
      searchMessage = "";
    } else if (key == ENTER || key == RETURN) {
      submitSearch();
    }
    return;
  }

  if (key == ' ') {
    handleClicks();
  }
  if (key == 'f' || key == 'F') {
    if (fadeMode == 0.0) {
      fadeMode = 1.0;
    } else {
      fadeMode = 0.0;
    }
  }
}

void mousePressed() {
  if (overSearchBox()) {
    searchFocused = true;
    return;
  }
  searchFocused = false;

  if (hoveredIndex != -1) {
    if (selectedIndex == hoveredIndex) {
      selectedIndex = -1;
      stopSound();
    } else {
      selectedIndex = hoveredIndex;
      startSound(hoveredIndex);
    }
  } else {
    selectedIndex = -1;
    stopSound();
    handleClicks();
  }
}

void handleClicks() {
  if (displayLimit >= soundTable.getRowCount()) {
    displayLimit = 5;
  } else {
    displayLimit = displayLimit + 5;
    if (displayLimit > soundTable.getRowCount()) {
      displayLimit = soundTable.getRowCount();
    }
  }
}
