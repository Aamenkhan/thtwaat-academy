const functions = require("firebase-functions");
const admin = require("firebase-admin");
const crypto = require("crypto");

admin.initializeApp();

const db = admin.firestore();
const messaging = admin.messaging();

// ─────────────────────────────────────────────────────────────────────────────
// HELPER: send FCM to a single FCM token
// ─────────────────────────────────────────────────────────────────────────────
async function sendFcm(token, title, body, data = {}) {
  if (!token) return;
  try {
    await messaging.send({
      token,
      notification: { title, body },
      data,
      android: { priority: "high" },
      apns: { payload: { aps: { sound: "default" } } },
    });
  } catch (e) {
    // Invalid / expired token — ignore silently
    functions.logger.warn("FCM send failed", { token, error: e.message });
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// HELPER: save notification document for a user
// ─────────────────────────────────────────────────────────────────────────────
async function saveNotification(userId, title, body, type) {
  await db.collection("notifications").add({
    userId,
    title,
    body,
    type,
    isRead: false,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  });
}

// ─────────────────────────────────────────────────────────────────────────────
// 1. sendNotificationOnLiveClass
//    Trigger: onCreate /liveClasses/{classId}
//    → Notify all enrolled students of that course
// ─────────────────────────────────────────────────────────────────────────────
exports.sendNotificationOnLiveClass = functions.firestore
  .document("liveClasses/{classId}")
  .onCreate(async (snap) => {
    const liveClass = snap.data();
    const { courseId, title, teacherName, scheduledAt } = liveClass;

    // Format scheduled time
    const date = scheduledAt.toDate
      ? scheduledAt.toDate()
      : new Date(scheduledAt);
    const dateStr = date.toLocaleString("en-IN", {
      day: "numeric",
      month: "short",
      hour: "2-digit",
      minute: "2-digit",
    });

    const notifTitle = `Live Class: ${title}`;
    const notifBody = `By ${teacherName} on ${dateStr}`;

    // Fetch enrollments for this course
    const enrollments = await db
      .collection("enrollments")
      .where("courseId", "==", courseId)
      .get();

    const batch = db.batch();

    for (const doc of enrollments.docs) {
      const studentId = doc.data().studentId;

      // Save in-app notification
      const notifRef = db.collection("notifications").doc();
      batch.set(notifRef, {
        userId: studentId,
        title: notifTitle,
        body: notifBody,
        type: "live_class",
        isRead: false,
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
      });

      // Send FCM push
      const userDoc = await db.collection("users").doc(studentId).get();
      const fcmToken = userDoc.data()?.fcmToken;
      await sendFcm(fcmToken, notifTitle, notifBody, { type: "live_class", courseId });
    }

    await batch.commit();
    functions.logger.info(`Notified ${enrollments.size} students for live class`, { classId: snap.id });
  });

// ─────────────────────────────────────────────────────────────────────────────
// 2. sendNotificationOnNewCourse
//    Trigger: onCreate /courses/{courseId}
//    → Send FCM to topic 'new_courses'
// ─────────────────────────────────────────────────────────────────────────────
exports.sendNotificationOnNewCourse = functions.firestore
  .document("courses/{courseId}")
  .onCreate(async (snap) => {
    const course = snap.data();
    const title = "New Course Available!";
    const body = `${course.title} by ${course.teacherName} — ₹${course.price}`;

    // Topic message reaches all subscribed devices at once
    await messaging.send({
      topic: "new_courses",
      notification: { title, body },
      data: { type: "new_course", courseId: snap.id },
      android: { priority: "high" },
      apns: { payload: { aps: { sound: "default" } } },
    });

    functions.logger.info("New course notification sent", { courseId: snap.id });
  });

// ─────────────────────────────────────────────────────────────────────────────
// 3. onPaymentSuccess
//    HTTP trigger — Razorpay webhook
//    Body: { razorpay_order_id, razorpay_payment_id,
//             razorpay_signature, userId, courseId, amount }
// ─────────────────────────────────────────────────────────────────────────────
exports.onPaymentSuccess = functions.https.onRequest(async (req, res) => {
  if (req.method !== "POST") {
    return res.status(405).send("Method Not Allowed");
  }

  const {
    razorpay_order_id,
    razorpay_payment_id,
    razorpay_signature,
    userId,
    courseId,
    amount,
  } = req.body;

  // ── Verify Razorpay signature ──────────────────────────────────────
  const secret = functions.config().razorpay?.secret || "";
  const expectedSig = crypto
    .createHmac("sha256", secret)
    .update(`${razorpay_order_id}|${razorpay_payment_id}`)
    .digest("hex");

  if (expectedSig !== razorpay_signature) {
    functions.logger.warn("Payment signature mismatch", { razorpay_payment_id });
    return res.status(400).json({ success: false, error: "Invalid signature" });
  }

  try {
    // ── Create enrollment ──────────────────────────────────────────────
    const enrollRef = db.collection("enrollments").doc();
    await enrollRef.set({
      enrollmentId: enrollRef.id,
      userId,
      studentId: userId,
      courseId,
      enrolledAt: admin.firestore.FieldValue.serverTimestamp(),
      isActive: true,
    });

    // ── Save payment record ────────────────────────────────────────────
    const payRef = db.collection("payments").doc();
    await payRef.set({
      paymentId: payRef.id,
      userId,
      courseId,
      amount: Number(amount),
      razorpayOrderId: razorpay_order_id,
      razorpayPaymentId: razorpay_payment_id,
      status: "success",
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    // ── Increment totalStudents on course ──────────────────────────────
    await db.collection("courses").doc(courseId).update({
      totalStudents: admin.firestore.FieldValue.increment(1),
    });

    // ── Notify student ─────────────────────────────────────────────────
    const courseDoc = await db.collection("courses").doc(courseId).get();
    const courseName = courseDoc.data()?.title || "Course";
    await saveNotification(
      userId,
      "Enrollment Confirmed!",
      `You are now enrolled in "${courseName}". Start learning!`,
      "payment"
    );

    const userDoc = await db.collection("users").doc(userId).get();
    await sendFcm(
      userDoc.data()?.fcmToken,
      "Enrollment Confirmed!",
      `You are now enrolled in "${courseName}"`,
      { type: "payment", courseId }
    );

    functions.logger.info("Payment verified & enrollment created", { userId, courseId });
    return res.status(200).json({ success: true, enrollmentId: enrollRef.id });
  } catch (err) {
    functions.logger.error("Payment processing error", { error: err.message });
    return res.status(500).json({ success: false, error: err.message });
  }
});

// ─────────────────────────────────────────────────────────────────────────────
// 4. generateCertificateOnCompletion
//    Trigger: onUpdate /progress/{progressId}
//    → If lessonsCompleted flips to true, auto-issue certificate
// ─────────────────────────────────────────────────────────────────────────────
exports.generateCertificateOnCompletion = functions.firestore
  .document("progress/{progressId}")
  .onUpdate(async (change) => {
    const before = change.before.data();
    const after = change.after.data();

    // Only act when lessonsCompleted just became true
    if (before.lessonsCompleted || !after.lessonsCompleted) return null;

    const { userId, courseId } = after;

    // Check all quizzes passed
    const quizzes = await db
      .collection("quizzes")
      .where("courseId", "==", courseId)
      .get();

    if (!quizzes.empty) {
      const passed = await db
        .collection("quizResults")
        .where("userId", "==", userId)
        .where("courseId", "==", courseId)
        .where("passed", "==", true)
        .get();

      // Not all quizzes passed yet
      if (passed.size < quizzes.size) return null;
    }

    // Check certificate doesn't already exist
    const existing = await db
      .collection("certificates")
      .where("userId", "==", userId)
      .where("courseId", "==", courseId)
      .limit(1)
      .get();

    if (!existing.empty) return null;

    // Fetch names
    const [userDoc, courseDoc] = await Promise.all([
      db.collection("users").doc(userId).get(),
      db.collection("courses").doc(courseId).get(),
    ]);

    const userName = userDoc.data()?.name || "Student";
    const courseName = courseDoc.data()?.title || "Course";

    // Generate unique verify code
    const verifyCode = crypto.randomBytes(6).toString("hex").toUpperCase();

    // Save certificate (PDF generation happens in Flutter client)
    const certRef = db.collection("certificates").doc();
    await certRef.set({
      certId: certRef.id,
      userId,
      courseId,
      userName,
      courseName,
      verifyCode,
      pdfUrl: "",
      issuedAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    // Notify student
    await saveNotification(
      userId,
      "Certificate Earned! 🎉",
      `Congratulations! You completed "${courseName}". Your certificate is ready.`,
      "certificate"
    );

    const fcmToken = userDoc.data()?.fcmToken;
    await sendFcm(
      fcmToken,
      "Certificate Earned! 🎉",
      `You completed "${courseName}". Download your certificate now!`,
      { type: "certificate", certId: certRef.id }
    );

    functions.logger.info("Certificate issued", { userId, courseId, certId: certRef.id });
    return null;
  });

// ─────────────────────────────────────────────────────────────────────────────
// 5. cleanupExpiredCoupons
//    Scheduled: every day at midnight (Asia/Kolkata)
// ─────────────────────────────────────────────────────────────────────────────
exports.cleanupExpiredCoupons = functions.pubsub
  .schedule("0 0 * * *")
  .timeZone("Asia/Kolkata")
  .onRun(async () => {
    const now = admin.firestore.Timestamp.now();

    const expired = await db
      .collection("coupons")
      .where("expiresAt", "<=", now)
      .get();

    if (expired.empty) {
      functions.logger.info("No expired coupons found");
      return null;
    }

    const batch = db.batch();
    expired.docs.forEach((doc) => batch.delete(doc.ref));
    await batch.commit();

    functions.logger.info(`Deleted ${expired.size} expired coupons`);
    return null;
  });

// ─────────────────────────────────────────────────────────────────────────────
// 6. getDashboardStats
//    Callable — admin only
//    Returns: totalStudents, totalTeachers, totalCourses, totalRevenue
// ─────────────────────────────────────────────────────────────────────────────
exports.getDashboardStats = functions.https.onCall(async (data, context) => {
  // Auth check
  if (!context.auth) {
    throw new functions.https.HttpsError("unauthenticated", "Login required");
  }

  // Admin check
  const callerDoc = await db.collection("users").doc(context.auth.uid).get();
  if (callerDoc.data()?.role !== "admin") {
    throw new functions.https.HttpsError("permission-denied", "Admins only");
  }

  // Run all counts in parallel
  const [students, teachers, courses, payments] = await Promise.all([
    db.collection("users").where("role", "==", "student").count().get(),
    db.collection("users").where("role", "==", "teacher").count().get(),
    db.collection("courses").count().get(),
    db.collection("payments").where("status", "==", "success").get(),
  ]);

  // Sum total revenue from successful payments
  const totalRevenue = payments.docs.reduce(
    (sum, doc) => sum + (doc.data().amount || 0),
    0
  );

  return {
    totalStudents: students.data().count,
    totalTeachers: teachers.data().count,
    totalCourses: courses.data().count,
    totalRevenue,
  };
});
