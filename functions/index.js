/* eslint-disable */

const functions = require("firebase-functions");
const admin = require("firebase-admin");

let localSecrets = {};
try {
    localSecrets = require("./secrets.local.js");
} catch (error) {
    localSecrets = {};
}

admin.initializeApp();

exports.sendAnnouncementNotification =
    functions.firestore
        .document("announcements/{id}")
        .onCreate(async (snap, context) => {
            const data = snap.data();

            const usersSnap = await admin.firestore()
                .collection("users")
                .get();

            const tokens = [];

            usersSnap.forEach((doc) => {
                const token = doc.data().fcmToken;
                if (token) tokens.push(token);
            });

            if (tokens.length === 0) return null;

            await admin.messaging().sendMulticast({
                tokens: tokens,
                notification: {
                    title: data.title,
                    body: data.content,
                },
                data: {
                    announcementId: context.params.id,
                },
            });

            return null;
        });

exports.generateTestQuestions = functions.https.onCall(async (data, context) => {
    if (!context.auth) {
        throw new functions.https.HttpsError(
            "unauthenticated",
            "You must be signed in to generate test questions.",
        );
    }

    const teacherDoc = await admin.firestore()
        .collection("users")
        .doc(context.auth.uid)
        .get();

    if (!teacherDoc.exists || teacherDoc.data().role !== "teacher") {
        throw new functions.https.HttpsError(
            "permission-denied",
            "Only teachers can generate tests.",
        );
    }

    const subjectName = (data.subjectName || "").toString().trim();
    const semesterId = (data.semesterId || "").toString().trim();
    const topic = (data.topic || "").toString().trim();
    const testType = (data.testType || "class").toString().trim();
    const instructions = (data.instructions || "").toString().trim();
    const questionCount = Number(data.questionCount || 5);
    const marksPerQuestion = Number(data.marksPerQuestion || 5);

    if (!subjectName || !semesterId) {
        throw new functions.https.HttpsError(
            "invalid-argument",
            "Subject and semester are required.",
        );
    }

    const geminiConfig = functions.config().gemini || {};
    const apiKey = process.env.GEMINI_API_KEY ||
        process.env.GOOGLE_API_KEY ||
        localSecrets.geminiApiKey ||
        geminiConfig.api_key;
    const model = process.env.GEMINI_MODEL ||
        geminiConfig.model ||
        "gemini-3-flash-preview";

    if (!apiKey) {
        throw new functions.https.HttpsError(
            "failed-precondition",
            "Gemini API key is not configured for Cloud Functions.",
        );
    }

    const systemPrompt = [
        "You create well-structured university tests.",
        "Return valid JSON only.",
        "Output schema:",
        "{",
        '"title": "string",',
        '"instructions": "string",',
        '"questions": [{"question": "string", "answer": "string", "marks": number}]',
        "}",
        "Questions should be concise, academically appropriate, and aligned",
        "to the requested subject, semester, and topic.",
    ].join(" ");

    const userPrompt = [
        `Create a ${testType} for ${subjectName}.`,
        `Semester: ${semesterId}.`,
        topic ? `Topic focus: ${topic}.` : "Use a balanced syllabus coverage.",
        instructions ? `Teacher instructions: ${instructions}.` : "",
        `Generate exactly ${questionCount} questions.`,
        `Each question should be worth ${marksPerQuestion} marks.`,
        "Include a short but complete answer key for each question.",
    ].join(" ");

    let response;
    try {
        response = await fetch(
            `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent`,
            {
            method: "POST",
            headers: {
                "Content-Type": "application/json",
                "x-goog-api-key": apiKey,
            },
            body: JSON.stringify({
                systemInstruction: {
                    parts: [
                        {
                            text: systemPrompt,
                        },
                    ],
                },
                contents: [
                    {
                        role: "user",
                        parts: [
                            {
                                text: userPrompt,
                            },
                        ],
                    },
                ],
                generationConfig: {
                    temperature: 0.7,
                    responseMimeType: "application/json",
                    responseSchema: {
                        type: "object",
                        properties: {
                            title: {type: "string"},
                            instructions: {type: "string"},
                            questions: {
                                type: "array",
                                items: {
                                    type: "object",
                                    properties: {
                                        question: {type: "string"},
                                        answer: {type: "string"},
                                        marks: {type: "integer"},
                                    },
                                    required: ["question", "answer", "marks"],
                                },
                            },
                        },
                        required: ["title", "instructions", "questions"],
                    },
                },
            }),
            },
        );
    } catch (error) {
        throw new functions.https.HttpsError(
            "unavailable",
            `Unable to reach Gemini: ${error.message}`,
        );
    }

    if (!response.ok) {
        const errorText = await response.text();
        throw new functions.https.HttpsError(
            "internal",
            `Gemini request failed: ${errorText}`,
        );
    }

    const payload = await response.json();
    const contentText = payload &&
        payload.candidates &&
        payload.candidates[0] &&
        payload.candidates[0].content &&
        payload.candidates[0].content.parts &&
        payload.candidates[0].content.parts[0] &&
        payload.candidates[0].content.parts[0].text;

    if (!contentText) {
        throw new functions.https.HttpsError(
            "internal",
            "Gemini returned an empty response.",
        );
    }

    let parsed;
    try {
        parsed = JSON.parse(contentText);
    } catch (error) {
        throw new functions.https.HttpsError(
            "internal",
            `Gemini returned invalid JSON: ${error.message}`,
        );
    }

    const questions = Array.isArray(parsed.questions) ? parsed.questions : [];
    if (!questions.length) {
        throw new functions.https.HttpsError(
            "internal",
            "Gemini did not return any questions.",
        );
    }

    return {
        title: parsed.title || `${subjectName} ${testType} test`,
        instructions: parsed.instructions || instructions,
        questions: questions.slice(0, questionCount).map((question) => ({
            question: (question.question || "").toString().trim(),
            answer: (question.answer || "").toString().trim(),
            marks: Number(question.marks || marksPerQuestion),
        })),
    };
});
