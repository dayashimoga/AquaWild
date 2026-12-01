// Supabase Edge Function: ai-hydration-coach
// Hardened OpenAI-compatible proxy with prompt sanitization, timeout guard,
// schema clamping, and context-aware deterministic server-side fallback.
import { serve } from "https://deno.land/std@0.168.0/http/server.ts";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

const VALID_BEVERAGES = new Set([
  "pure_water",
  "sparkling_water",
  "coconut_water",
  "green_tea",
  "herbal_tea",
  "black_coffee",
  "espresso",
  "fresh_orange_juice",
  "electrolyte_drink",
  "kombucha",
  "milk_whole",
  "almond_milk",
  "bone_broth",
  "lemon_water",
  "matcha_latte",
  "protein_shake",
]);

interface RequestPayload {
  companion?: {
    id?: string;
    name?: string;
    species?: string;
  };
  status?: {
    currentIntakeMl?: number;
    targetGoalMl?: number;
    percentage?: number;
    localHour?: number;
    streakDays?: number;
  };
  weather?: {
    temperatureC?: number;
    humidity?: number;
    condition?: string;
    city?: string;
  };
  activities?: Array<{
    type?: string;
    durationMinutes?: number;
    sweatLossMl?: number;
  }>;
}

function sanitizeText(raw: unknown, maxLen: number, fallback: string): string {
  if (typeof raw !== "string") return fallback;
  const cleaned = raw
    .replace(/[\u0000-\u001F\u007F<>`{}[\]]/g, " ")
    .replace(/\s+/g, " ")
    .trim()
    .slice(0, maxLen);
  return cleaned.length > 0 ? cleaned : fallback;
}

function buildEdgeHeuristicFallback(payload: RequestPayload) {
  const companionName = sanitizeText(payload.companion?.name, 36, "Ruby");
  const city = sanitizeText(payload.weather?.city, 48, "your sanctuary");
  const condition = sanitizeText(payload.weather?.condition, 48, "Clear");
  const tempC = Number(payload.weather?.temperatureC ?? 22);
  const currentMl = Math.max(0, Number(payload.status?.currentIntakeMl ?? 0));
  const targetMl = Math.max(500, Number(payload.status?.targetGoalMl ?? 2500));
  const percentage = Number(payload.status?.percentage ?? Math.round((currentMl / targetMl) * 100));
  const hour = Number(payload.status?.localHour ?? 12);
  const totalSweat = (payload.activities ?? []).reduce(
    (sum, a) => sum + Math.max(0, Number(a?.sweatLossMl ?? 0)),
    0,
  );

  if (totalSweat > 300) {
    return {
      headline: "Electrolyte Restoration Active",
      message: `${companionName} logged ~${Math.round(totalSweat)}ml workout sweat loss. Replenish cellular electrolytes with a cool 350ml electrolyte blend.`,
      recommendedIntakeMl: 350,
      suggestedBeverageId: "electrolyte_drink",
      electrolyteFocus: true,
      urgency: "high",
      scenario: "workoutRecovery",
      reasoningTags: ["Edge Fallback", "Workout Recovery", "Electrolytes"],
      isFromOfflineHeuristic: true,
    };
  }

  if (tempC > 28) {
    return {
      headline: "Heat Index Hydration Shield",
      message: `Ambient warmth in ${city} reached ${tempC.toFixed(1)}°C (${condition}). Sip 300ml of pure water steadily to offset heatwave loss.`,
      recommendedIntakeMl: 300,
      suggestedBeverageId: "pure_water",
      electrolyteFocus: tempC > 32,
      urgency: "high",
      scenario: "heatDefense",
      reasoningTags: ["Edge Fallback", "Heat Shield", condition],
      isFromOfflineHeuristic: true,
    };
  }

  if (hour >= 5 && hour < 10 && currentMl < 500) {
    return {
      headline: "Morning Metabolism Awakening",
      message: `Good morning! Rehydrate overnight respiration loss with 400ml lemon water alongside ${companionName}.`,
      recommendedIntakeMl: 400,
      suggestedBeverageId: "lemon_water",
      electrolyteFocus: false,
      urgency: "normal",
      scenario: "morningBriefing",
      reasoningTags: ["Edge Fallback", "Morning Briefing", companionName],
      isFromOfflineHeuristic: true,
    };
  }

  if (percentage >= 100) {
    return {
      headline: "Hydration Target Conquered!",
      message: `You hit ${Math.round(percentage)}% of your goal. Wind down calmly with 150ml herbal tea while ${companionName} rests happily.`,
      recommendedIntakeMl: 150,
      suggestedBeverageId: "herbal_tea",
      electrolyteFocus: false,
      urgency: "low",
      scenario: "goalComplete",
      reasoningTags: ["Edge Fallback", "Goal Complete", companionName],
      isFromOfflineHeuristic: true,
    };
  }

  const remaining = Math.max(0, Math.round(targetMl - currentMl));
  return {
    headline: "Rhythmic Hydration Flow",
    message: `You are at ${Math.round(percentage)}% of your target with ${remaining}ml remaining in ${city}. Sip 250ml of pure water to stay on cadence.`,
    recommendedIntakeMl: 250,
    suggestedBeverageId: "pure_water",
    electrolyteFocus: false,
    urgency: "normal",
    scenario: "steadyRhythm",
    reasoningTags: ["Edge Cache", condition, companionName],
    isFromOfflineHeuristic: true,
  };
}

serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  let payload: RequestPayload = {};
  try {
    payload = (await req.json()) as RequestPayload;
  } catch {
    payload = {};
  }

  try {
    const openAiApiKey = Deno.env.get("OPENAI_API_KEY");
    if (!openAiApiKey) {
      return new Response(JSON.stringify(buildEdgeHeuristicFallback(payload)), {
        headers: { ...corsHeaders, "Content-Type": "application/json" },
        status: 200,
      });
    }

    const companionName = sanitizeText(payload.companion?.name, 36, "Ruby");
    const species = sanitizeText(payload.companion?.species, 48, "Red Panda");
    const sanitizedContext = {
      companion: {
        id: sanitizeText(payload.companion?.id, 32, "red_panda"),
        name: companionName,
        species,
      },
      status: {
        currentIntakeMl: Math.max(0, Number(payload.status?.currentIntakeMl ?? 0)),
        targetGoalMl: Math.max(500, Number(payload.status?.targetGoalMl ?? 2500)),
        percentage: Math.max(0, Number(payload.status?.percentage ?? 0)),
        localHour: Number(payload.status?.localHour ?? 12),
        streakDays: Math.max(0, Number(payload.status?.streakDays ?? 0)),
      },
      weather: {
        temperatureC: Number(payload.weather?.temperatureC ?? 22),
        humidity: Number(payload.weather?.humidity ?? 50),
        condition: sanitizeText(payload.weather?.condition, 60, "Clear"),
        city: sanitizeText(payload.weather?.city, 48, "Sanctuary"),
      },
      activities: (payload.activities ?? []).slice(0, 6).map((a) => ({
        type: sanitizeText(a?.type, 24, "walk"),
        durationMinutes: Math.max(0, Math.min(600, Number(a?.durationMinutes ?? 0))),
        sweatLossMl: Math.max(0, Math.min(3000, Number(a?.sweatLossMl ?? 0))),
      })),
    };

    const systemPrompt = `You are ${companionName} the ${species}, a sentient hydration companion in AquaWild.
Provide concise, medically sound guidance. Return ONLY a valid JSON object:
{
  "headline": "Short title (max 5 words)",
  "message": "Inspiring 2-sentence advice",
  "recommendedIntakeMl": 250,
  "suggestedBeverageId": "pure_water",
  "electrolyteFocus": false,
  "urgency": "normal",
  "scenario": "steadyRhythm",
  "reasoningTags": ["Tag 1", "Tag 2"]
}`;

    const controller = new AbortController();
    const timeoutId = setTimeout(() => controller.abort(), 7500);

    try {
      const res = await fetch("https://api.openai.com/v1/chat/completions", {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          Authorization: `Bearer ${openAiApiKey}`,
        },
        body: JSON.stringify({
          model: "gpt-4o-mini",
          response_format: { type: "json_object" },
          messages: [
            { role: "system", content: systemPrompt },
            { role: "user", content: JSON.stringify(sanitizedContext) },
          ],
          temperature: 0.7,
          max_tokens: 320,
        }),
        signal: controller.signal,
      });

      if (!res.ok) {
        return new Response(JSON.stringify(buildEdgeHeuristicFallback(payload)), {
          headers: { ...corsHeaders, "Content-Type": "application/json" },
          status: 200,
        });
      }

      const data = await res.json();
      const rawContent = JSON.parse(data.choices?.[0]?.message?.content ?? "{}");
      const rawBeverageId = String(rawContent.suggestedBeverageId ?? "pure_water");
      const safeResponse = {
        headline: sanitizeText(rawContent.headline, 64, "Hydration Insight"),
        message: sanitizeText(rawContent.message, 280, "Keep steady hydration momentum today."),
        recommendedIntakeMl: Math.max(
          50,
          Math.min(1500, Math.round(Number(rawContent.recommendedIntakeMl ?? 250))),
        ),
        suggestedBeverageId: VALID_BEVERAGES.has(rawBeverageId)
          ? rawBeverageId
          : "pure_water",
        electrolyteFocus: Boolean(rawContent.electrolyteFocus),
        urgency: sanitizeText(rawContent.urgency, 16, "normal"),
        scenario: sanitizeText(rawContent.scenario, 24, "steadyRhythm"),
        reasoningTags: Array.isArray(rawContent.reasoningTags)
          ? rawContent.reasoningTags
              .slice(0, 4)
              .map((t: unknown) => sanitizeText(t, 24, "Hydration"))
          : ["AI Coach", companionName],
        isFromOfflineHeuristic: false,
      };

      return new Response(JSON.stringify(safeResponse), {
        headers: { ...corsHeaders, "Content-Type": "application/json" },
        status: 200,
      });
    } finally {
      clearTimeout(timeoutId);
    }
  } catch {
    return new Response(JSON.stringify(buildEdgeHeuristicFallback(payload)), {
      headers: { ...corsHeaders, "Content-Type": "application/json" },
      status: 200,
    });
  }
});
