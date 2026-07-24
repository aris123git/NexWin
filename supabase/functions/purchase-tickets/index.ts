// ScratchWin — Edge Function: purchase-tickets
// Achat loterie via Mobile Money / carte → génération tickets serveur.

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
    if (!authHeader) return json({ error: 'Missing Authorization' }, 401)

    const supabase = createClient(
      Deno.env.get('SUPABASE_URL')!,
      Deno.env.get('SUPABASE_ANON_KEY')!,
      { global: { headers: { Authorization: authHeader } } },
    )

    const { data: { user }, error: userError } = await supabase.auth.getUser()
    if (userError || !user) return json({ error: 'Unauthorized' }, 401)

    const body = await req.json()
    const gameId = body?.game_id as string | undefined
    const quantity = Number(body?.quantity ?? 0)
    const provider = body?.provider as string | undefined
    const phone = body?.phone as string | undefined

    if (!gameId || !provider || quantity < 1) {
      return json({ error: 'game_id, provider et quantity requis' }, 400)
    }

    const { data, error } = await supabase.rpc('purchase_lottery_tickets', {
      p_game_id: gameId,
      p_quantity: quantity,
      p_provider: provider,
      p_phone: phone ?? null,
      p_client_meta: {
        platform: body?.platform ?? 'flutter',
        app_version: body?.app_version ?? null,
        device_id_hash: body?.device_id_hash ?? null,
      },
    })

    if (error) {
      return json({ error: mapError(error.message), code: error.code }, 400)
    }

    return json(data, 200)
  } catch (err) {
    console.error(err)
    return json({ error: 'Internal server error' }, 500)
  }
})

function mapError(raw: string): string {
  if (raw.includes('DAILY_SPEND_LIMIT')) return 'Limite de dépense journalière atteinte'
  if (raw.includes('FRAUD_SUSPECTED')) return 'Activité suspecte détectée — compte restreint'
  if (raw.includes('ACCOUNT_RESTRICTED')) return 'Compte restreint'
  if (raw.includes('INSUFFICIENT_TICKET_STOCK')) return 'Stock de tickets insuffisant'
  if (raw.includes('MAX_TICKETS_EXCEEDED')) return 'Quantité maximale dépassée'
  if (raw.includes('GAME_UNAVAILABLE')) return 'Jeu indisponible'
  return raw
}

function json(payload: unknown, status = 200) {
  return new Response(JSON.stringify(payload), {
    status,
    headers: { ...corsHeaders, 'Content-Type': 'application/json' },
  })
}
