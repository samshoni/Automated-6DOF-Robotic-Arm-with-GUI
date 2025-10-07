#include <Servo.h>   // Include Servo library

// Declare Servo objects for each joint
Servo servo_0; // Base
Servo servo_1; // Forearm
Servo servo_2; // Arm
Servo servo_3; // Wrist Yaw
Servo servo_4; // Wrist Pitch
Servo servo_5; // Claw / Gripper

void setup() {
  Serial.begin(9600);  // Start serial communication

  // Attach servos to digital pins on Arduino
  servo_0.attach(2);  // Base servo on pin 2
  servo_1.attach(3);  // Forearm servo on pin 3
  servo_2.attach(4);  // Arm servo on pin 4
  servo_3.attach(5);  // Wrist Yaw servo on pin 5
  servo_4.attach(6);  // Wrist Pitch servo on pin 6
  servo_5.attach(7);  // Claw servo on pin 7
}

void loop() {
  if (Serial.available() > 0) {
    String input = Serial.readStringUntil('\n');  // Read command line
    input.trim(); // Remove whitespace

    if (input.length() < 3) return;  // Ignore if too short

    int servoIndex = input.substring(0, 1).toInt();  // Servo number (1 to 6)
    int servoValue = input.substring(2).toInt();     // Angle (0 to 180)

    // Map servo index to correct servo and write angle
    switch (servoIndex) {
      case 1:
        servo_0.write(servoValue);  // Base
        break;
      case 2:
        servo_1.write(servoValue);  // Forearm
        break;
      case 3:
        servo_2.write(servoValue);  // Arm
        break;
      case 4:
        servo_3.write(servoValue);  // Wrist Yaw
        break;
      case 5:
        servo_4.write(servoValue);  // Wrist Pitch
        break;
      case 6:
        servo_5.write(servoValue);  // Claw
        break;
      default:
        Serial.println("⚠️ Invalid servo index");
        break;
    }

    // Print feedback for debugging
    Serial.print("Moved Servo ");
    Serial.print(servoIndex);
    Serial.print(" to ");
    Serial.print(servoValue);
    Serial.println("°");
  }
}
