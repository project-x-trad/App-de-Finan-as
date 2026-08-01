import { serve } from "https://deno.land/std@0.168.0/http/server.ts"
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.21.0"

const corsHeaders = {
    'Access-Control-Allow-Origin': '*',
    'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
}

serve(async (req) => {
    // Handle CORS preflight request
    if (req.method === 'OPTIONS') {
        return new Response('ok', { headers: corsHeaders })
    }

    try {
        // 1. Get the Auth user
        const authHeader = req.headers.get('Authorization')!
        const supabaseClient = createClient(
            Deno.env.get('SUPABASE_URL') ?? '',
            Deno.env.get('SUPABASE_ANON_KEY') ?? '',
            { global: { headers: { Authorization: authHeader } } }
        )

        const {
            data: { user },
        } = await supabaseClient.auth.getUser()

        if (!user) {
            throw new Error('Unauthorized')
        }

        // 2. Rate Limiting / Premium Check
        const { data: profile, error: profileError } = await supabaseClient
            .from('profiles')
            .select('is_premium')
            .eq('id', user.id)
            .single()

        if (profileError || !profile) {
            throw new Error('Profile not found')
        }

        // 3. Get the Request Body
        const { prompt, imageBase64 } = await req.json()

        if (!imageBase64) {
            throw new Error('No image provided')
        }

        // 4. Call Groq API (Server-side)
        const groqApiKey = Deno.env.get('GROQ_API_KEY') // MUST BE SET IN SUPABASE DASHBOARD
        if (!groqApiKey) {
            throw new Error('Server misconfiguration: GROQ_API_KEY missing')
        }

        const payload = {
            messages: [
                {
                    role: "user",
                    content: [
                        { type: "text", text: prompt || "Analyze this receipt and extract: date, total amount, merchant name, and category. Return ONLY valid JSON." },
                        { type: "image_url", image_url: { url: `data:image/jpeg;base64,${imageBase64}` } }
                    ]
                }
            ],
            model: "llama-3.2-90b-vision-preview",
            temperature: 0.1,
            max_tokens: 1024,
            response_format: { type: "json_object" }
        };

        const response = await fetch("https://api.groq.com/openai/v1/chat/completions", {
            method: "POST",
            headers: {
                "Authorization": `Bearer ${groqApiKey}`,
                "Content-Type": "application/json"
            },
            body: JSON.stringify(payload)
        });

        if (!response.ok) {
            const errText = await response.text();
            throw new Error(`Groq API Error: ${errText}`);
        }

        const data = await response.json()
        const resultText = data.choices[0].message.content

        return new Response(
            JSON.stringify({ result: resultText }),
            {
                headers: { ...corsHeaders, 'Content-Type': 'application/json' },
                status: 200,
            }
        )

    } catch (error) {
        return new Response(
            JSON.stringify({ error: error.message }),
            {
                headers: { ...corsHeaders, 'Content-Type': 'application/json' },
                status: 400,
            }
        )
    }
})
