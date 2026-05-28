// Admin shared utilities
async function adminGuard() {
  const { data: { user } } = await supabaseClient.auth.getUser()
  if (!user) { window.location.href = '/auth.html'; return false; }
  const { data: profile } = await supabaseClient
    .from('users')
    .select('role')
    .eq('id', user.id)
    .single()
  if (!profile || profile.role !== 'admin') {
    window.location.href = '/index.html'
    return false
  }
  return true
}

function showModal(modalId) {
  document.getElementById(modalId).classList.add('active')
}

function hideModal(modalId) {
  document.getElementById(modalId).classList.remove('active')
}

function setLoading(btn, loading) {
  if (loading) {
    btn.disabled = true
    btn.innerHTML = '<span class="spinner"></span> Loading...'
  } else {
    btn.disabled = false
    btn.innerHTML = btn.dataset.defaultText || 'Submit'
  }
}

function escapeHtml(text) {
  const div = document.createElement('div')
  div.textContent = text
  return div.innerHTML
}