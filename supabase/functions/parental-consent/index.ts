import { handleCors } from '../_shared/cors.ts';
import {
  errorResponse,
  HttpError,
  jsonResponse,
  readJson,
  requireString,
} from '../_shared/http.ts';
import { authenticateRequest } from '../_shared/supabase.ts';

Deno.serve(async (req) => {
  const cors = handleCors(req);
  if (cors) return cors;

  try {
    if (req.method !== 'POST') {
      throw new HttpError(405, 'Method not allowed');
    }

    const payload = await readJson(req);
    const childId = requireString(payload, 'childId');
    const action = requireString(payload, 'action');

    if (action !== 'grant' && action !== 'revoke') {
      throw new HttpError(400, 'action must be grant or revoke');
    }

    const { userId: parentId, adminClient } = await authenticateRequest(req);
    const { data: parent, error: parentError } = await adminClient
      .from('users')
      .select('id, role')
      .eq('id', parentId)
      .single();

    if (parentError || !parent) {
      throw new HttpError(404, 'Parent profile not found');
    }

    if (parent.role !== 'parent' && parent.role !== 'admin') {
      throw new HttpError(403, 'Only parent accounts can manage consent');
    }

    const now = new Date().toISOString();

    if (action === 'grant') {
      const { data: relation, error: relationError } = await adminClient
        .from('parent_child_relations')
        .upsert(
          {
            parent_id: parentId,
            child_id: childId,
            status: 'granted',
            consent_granted_at: now,
            revoked_at: null,
          },
          { onConflict: 'parent_id,child_id' },
        )
        .select('id, parent_id, child_id, status, consent_granted_at')
        .single();

      if (relationError || !relation) {
        throw new HttpError(
          500,
          'Unable to grant parental consent',
          relationError,
        );
      }

      const { error: childError } = await adminClient
        .from('users')
        .update({
          parental_consent_status: 'granted',
          consented_by: parentId,
          consented_at: now,
        })
        .eq('id', childId)
        .eq('role', 'child');

      if (childError) {
        throw new HttpError(500, 'Unable to update child consent', childError);
      }

      return jsonResponse({ relation });
    }

    const { data: relation, error: relationError } = await adminClient
      .from('parent_child_relations')
      .update({
        status: 'revoked',
        revoked_at: now,
      })
      .eq('parent_id', parentId)
      .eq('child_id', childId)
      .select('id, parent_id, child_id, status, revoked_at')
      .single();

    if (relationError || !relation) {
      throw new HttpError(404, 'Parent-child relation not found');
    }

    const { error: childError } = await adminClient
      .from('users')
      .update({
        parental_consent_status: 'revoked',
        consented_by: null,
        consented_at: null,
      })
      .eq('id', childId)
      .eq('role', 'child');

    if (childError) {
      throw new HttpError(500, 'Unable to update child consent', childError);
    }

    return jsonResponse({ relation });
  } catch (error) {
    return errorResponse(error);
  }
});
