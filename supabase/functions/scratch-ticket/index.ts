// ScratchWin — Edge Function: scratch-ticket
// Valide l'appelant, délègue le tirage à scratch_ticket_secure (Postgres).
// Le résultat n'est JAMAIS calculé côté client.

import { createClient } from 'https://esm.sh/@supabase/supabase-js@2.49.1'

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers':
    'authorization, x-client-info, apikey, content-type',
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders })
  }

  try {
    const authHeader = req.headers.get('Authorization')
    if (!authHeader) {
      return json({ error: 'Missing Authorization header' }, 401)
    }

    const supabaseUrl = Deno.env.get('SUPABASE_URL')!
    const supabaseAnonKey = Deno.env.get('SUPABASE_ANON_KEY')!
    const supabase = createClient(supabaseUrl, supabaseAnonKey, {
      global: { headers: { Authorization: authHeader } },
    })

    const {
      data: { user },
      error: userError,
    } = await supabase.auth.getUser()

    if (userError || !user) {
      return json({ error: 'Unauthorized' }, 401)
    }

    const body = await req.json()
    const ticketId = body?.ticket_id as string | undefined
    if (!ticketId) {
      return json({ error: 'ticket_id is required' }, 400)
    }

    const clientMeta = {
      platform: body?.platform ?? 'unknown',
      app_version: body?.app_version ?? null,
      device_id_hash: body?.device_id_hash ?? null,
      scratched_at_client: body?.scratched_at_client ?? null,
    }

    const { data, error } = await supabase.rpc('scratch_ticket_secure', {
      p_ticket_id: ticketId,
      p_client_meta: clientMeta,
    })

    if (error) {
      const code = error.code ?? 'SCRATCH_ERROR'
      const message = mapError(error.message ?? code)
      return json({ error: message, code }, 400)
    }

    return json(data, 200)
  } catch (err) {
    console.error('scratch-ticket error', err)
    return json({ error: 'Internal server error' }, 500)
  }
})

function mapError(raw: string): string {
  if (raw.includes('TICKET_ALREADY_SCRATCHED')) {
    return 'Ce ticket a déjà été gratté'
  }
  if (raw.includes('TICKET_NOT_OWNED')) {
    return 'Ce ticket ne vous appartient pas'
  }
  if (raw.includes('TICKET_EXPIRED')) {
    return 'Ce ticket a expiré'
  }
  if (raw.includes('CAMPAIGN_NOT_ACTIVE')) {
    return 'Cette campagne n\'est plus active'
  }
  if (raw.includes('TICKET_NOT_FOUND')) {
    return 'Ticket introuvable'
  }
  return raw
}

function json(payload: unknown, status = 200) {
  return new Response(JSON.stringify(payload), {
    status,
    headers: { ...corsHeaders, 'Content-Type': 'application/json' },
  })
}
