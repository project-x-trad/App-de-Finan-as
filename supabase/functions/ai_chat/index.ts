import { serve } from "https://deno.land/std@0.168.0/http/server.ts"
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.21.0"

const corsHeaders = {
    'Access-Control-Allow-Origin': '*',
    'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
}

// SECURITY NOTICE: In a production environment with CLI access, use 'supabase secrets set GROQ_API_KEY=...'
// For this portable setup, we secure it here on the SERVER SIDE (not visible to client).
const GROQ_API_KEY = Deno.env.get('GROQ_API_KEY') ?? '';

serve(async (req) => {
    // 1. Handle CORS
    if (req.method === 'OPTIONS') {
        return new Response('ok', { headers: corsHeaders })
    }

    try {
        // 2. Validate User Auth (Must be logged in)
        const authHeader = req.headers.get('Authorization')!
        const supabaseClient = createClient(
            Deno.env.get('SUPABASE_URL') ?? '',
            Deno.env.get('SUPABASE_ANON_KEY') ?? '',
            { global: { headers: { Authorization: authHeader } } }
        )

        const { data: { user }, error: authError } = await supabaseClient.auth.getUser()
        if (authError || !user) {
            throw new Error('Unauthorized: You must be logged in.')
        }

        // 3. Parse Request
        const { messages, temperature } = await req.json()

        if (!messages || !Array.isArray(messages)) {
            throw new Error('Invalid request: messages array required')
        }

        // 4. Call Groq API
        const payload = {
            model: "llama-3.3-70b-versatile",
            messages: messages,
            temperature: temperature || 0.7
        };

        const response = await fetch("https://api.groq.com/openai/v1/chat/completions", {
            method: "POST",
            headers: {
                "Authorization": `Bearer ${GROQ_API_KEY}`,
                "Content-Type": "application/json"
            },
            body: JSON.stringify(payload)
        });

        if (!response.ok) {
            const errText = await response.text();
            console.error('Groq API Error:', errText);
            throw new Error(`Groq Provider Error: ${response.status}`);
        }

        const data = await response.json()

        // 5. Return Result
        return new Response(
            JSON.stringify(data),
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
