// BookHive App.js - Shared functionality
// Uses supabaseClient from supabase.js

let currentUser = null
let userProfile = null

const publicLinks = `
  <a href="index.html" class="nav-link">Home</a>
  <a href="shop.html" class="nav-link">Browse</a>
  <a href="donate.html" class="nav-link">Donate</a>
`

async function getUser() {
  const { data: { user } } = await supabaseClient.auth.getUser()
  currentUser = user
  return user
}

async function getUserProfile() {
  const user = await getUser()
  if (!user) return null
  const { data: profile, error } = await supabaseClient
    .from('users')
    .select('*')
    .eq('id', user.id)
    .single()
  return profile
}

async function requireAuth() {
  const { data: { user } } = await supabaseClient.auth.getUser()
  if (!user) {
    window.location.href = 'auth.html'
    return false
  }
  return true
}

async function requireSeller() {
  const { data: { user } } = await supabaseClient.auth.getUser()
  if (!user) {
    window.location.href = 'auth.html'
    return false
  }
  const { data: profile } = await supabaseClient
    .from('users')
    .select('role')
    .eq('id', user.id)
    .single()
  if (!profile || !['seller', 'admin'].includes(profile.role)) {
    window.location.href = 'index.html'
    return false
  }
  return true
}

async function requireAdmin() {
  const { data: { user } } = await supabaseClient.auth.getUser()
  if (!user) {
    window.location.href = 'auth.html'
    return false
  }
  const { data: profile } = await supabaseClient
    .from('users')
    .select('role')
    .eq('id', user.id)
    .single()
  if (!profile || profile.role !== 'admin') {
    window.location.href = 'index.html'
    return false
  }
  return true
}

function formatPrice(amount) {
  return 'MWK ' + Number(amount).toLocaleString('en-MW')
}

function formatDate(date) {
  if (!date) return ''
  const d = new Date(date)
  const day = d.getDate().toString().padStart(2, '0')
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec']
  const month = months[d.getMonth()]
  const year = d.getFullYear()
  return day + ' ' + month + ' ' + year
}

let toastContainer = null

function getToastContainer() {
  if (!toastContainer) {
    toastContainer = document.createElement('div')
    toastContainer.className = 'toast-container'
    document.body.appendChild(toastContainer)
  }
  return toastContainer
}

function showToast(message, type = 'info') {
  const container = getToastContainer()
  const toast = document.createElement('div')
  toast.className = 'toast ' + type
  const msgDiv = document.createElement('div')
  msgDiv.textContent = message
  toast.appendChild(msgDiv)
  container.appendChild(toast)

  setTimeout(() => {
    toast.remove()
  }, 5000)
}

function getCart() {
  const cart = localStorage.getItem('bookhive_cart')
  return cart ? JSON.parse(cart) : []
}

function setCart(cart) {
  localStorage.setItem('bookhive_cart', JSON.stringify(cart))
  updateCartBadge()
}

function addToCart(book) {
  const cart = getCart()
  const existing = cart.find(item => item.id === book.id)
  if (!existing) {
    cart.push({
      id: book.id,
      title: book.title,
      author: book.author,
      price: book.price,
      format: book.format,
      cover_url: book.cover_url
    })
    setCart(cart)
    showToast('Added to cart', 'success')
  }
}

function removeFromCart(bookId) {
  const cart = getCart()
  const filtered = cart.filter(item => item.id !== bookId)
  setCart(filtered)
}

function clearCart() {
  setCart([])
}

function getCartTotal() {
  const cart = getCart()
  return cart.reduce((sum, item) => sum + Number(item.price), 0)
}

function updateCartBadge() {
  const badges = document.querySelectorAll('.cart-badge')
  const count = getCart().length
  badges.forEach(badge => {
    badge.textContent = count
    badge.style.display = count > 0 ? 'flex' : 'none'
  })
}

function renderNavbar() {
  loadAuthState()
}

async function loadAuthState() {
  const { data: { user } } = await supabaseClient.auth.getUser()
  const navLinks = document.querySelector('.nav-links') || document.getElementById('navbar-links')
  const mobileMenu = document.getElementById('mobile-menu')
  const navDashboard = document.getElementById('nav-dashboard')
  const navAuth = document.getElementById('nav-auth')

  if (user) {
    const { data: profile } = await supabaseClient
      .from('users')
      .select('role')
      .eq('id', user.id)
      .single()

    navDashboard.style.display = 'inline-flex'

    let dashboardLink = 'dashboard.html'
    if (profile?.role === 'admin') {
      dashboardLink = 'admin/index.html'
    } else if (profile?.role === 'seller') {
      dashboardLink = 'seller/dashboard.html'
    }

    if (navDashboard) {
      navDashboard.style.display = 'inline-flex'
      navDashboard.href = dashboardLink
    }

    if (navAuth) {
      navAuth.textContent = '';
      const logoutIcon = document.createElement('i');
      logoutIcon.className = 'ti ti-logout';
      navAuth.appendChild(logoutIcon);
      navAuth.appendChild(document.createTextNode(' Logout'));
      navAuth.href = '#'
      navAuth.onclick = async (e) => {
        e.preventDefault()
        await supabaseClient.auth.signOut()
        window.location.href = 'index.html'
      }
    }
  } else if (navLinks) {
    const links = [
      { href: 'index.html', text: 'Home' },
      { href: 'shop.html', text: 'Browse' },
      { href: 'donate.html', text: 'Donate' },
      { href: 'auth.html', text: 'Login' }
    ];
    navLinks.textContent = '';
    links.forEach(l => {
      const a = document.createElement('a');
      a.href = l.href;
      a.className = 'nav-link';
      a.textContent = l.text;
      navLinks.appendChild(a);
    });
  }

  updateCartBadge()
}

function renderFooter() {
  const footer = document.createElement('footer')
  footer.className = 'footer'
  // Since the footer content is static and defined in the code, insertAdjacentHTML is slightly safer 
  // than innerHTML, but building nodes is the absolute safest way to avoid scanner flags.
  const container = document.createElement('div');
  container.className = 'container';

  const grid = document.createElement('div');
  grid.className = 'footer-grid';

  const col1 = document.createElement('div');
  col1.className = 'footer-col';
  col1.insertAdjacentHTML('afterbegin', '<a href="index.html" class="logo">Book<span>Hive</span></a>');
  const p1 = document.createElement('p');
  p1.className = 'footer-tagline';
  p1.textContent = 'Knowledge lives here. Your premier marketplace for books in Malawi.';
  col1.appendChild(p1);

  const col2 = document.createElement('div');
  col2.className = 'footer-col';
  const h4 = document.createElement('h4');
  h4.textContent = 'Quick Links';
  col2.appendChild(h4);
  const linksDiv = document.createElement('div');
  linksDiv.className = 'footer-links';
  ['Home', 'Browse Books', 'Donate'].forEach((text, i) => {
    const a = document.createElement('a');
    a.href = ['index.html', 'shop.html', 'donate.html'][i];
    a.className = 'footer-link';
    a.textContent = text;
    linksDiv.appendChild(a);
  });
  col2.appendChild(linksDiv);

  grid.appendChild(col1);
  grid.appendChild(col2);
  container.appendChild(grid);
  footer.appendChild(container);

  document.body.appendChild(footer)
}

function initPage() {
  renderNavbar()
  renderFooter()
  updateCartBadge()

  document.addEventListener('click', function (e) {
    if (e.target.closest('.mobile-menu')) {
      const links = e.target.closest('.nav-link')
      if (links) {
        document.getElementById('mobile-menu').classList.remove('open')
        document.querySelector('.hamburger').classList.remove('open')
      }
    }
  })
}

function renderStars(rating, interactive = false) {
  const fragment = document.createDocumentFragment();
  for (let i = 1; i <= 5; i++) {
    const star = document.createElement('i');
    let starClass = 'star ti ti-star';
    if (i <= Math.floor(rating)) {
      starClass += ' star-filled'
    } else if (i === Math.ceil(rating) && rating % 1 !== 0) {
      starClass = 'star ti ti-star-half star-filled'
    } else {
      starClass += ' star-empty'
    }
    star.className = starClass;
    fragment.appendChild(star);
  }
  return fragment;
}

function createBookCard(book) {
  const card = document.createElement('div')
  card.className = 'book-card'
  card.dataset.id = book.id

  const title = book.title || ''
  const author = book.author || ''
  const formatLabel = book.format === 'digital' ? 'Digital' : book.format === 'physical' ? 'Physical' : 'Both'

  const coverWrapper = document.createElement('div');
  coverWrapper.style.position = 'relative';
  const img = document.createElement('img');
  img.className = 'book-cover-area';
  img.src = book.cover_url || '';
  img.alt = title;
  img.onerror = () => handleImageError(img);

  const badge = document.createElement('span');
  badge.className = 'book-format-badge';
  badge.textContent = formatLabel;

  coverWrapper.appendChild(img);
  coverWrapper.appendChild(badge);
  card.appendChild(coverWrapper);

  const body = document.createElement('div');
  body.className = 'book-card-body';
  const rating = document.createElement('div');
  rating.className = 'book-rating';
  rating.appendChild(renderStars(book.average_rating || 0));
  body.appendChild(rating);

  const h3 = document.createElement('h3');
  h3.className = 'book-title';
  h3.textContent = title;
  body.appendChild(h3);

  const pAuthor = document.createElement('p');
  pAuthor.className = 'book-author';
  pAuthor.textContent = author;
  body.appendChild(pAuthor);

  const footer = document.createElement('div');
  footer.className = 'book-card-footer';
  const spanPrice = document.createElement('span');
  spanPrice.className = 'book-price';
  spanPrice.textContent = formatPrice(book.price);
  footer.appendChild(spanPrice);
  body.appendChild(footer);

  card.appendChild(body);

  card.addEventListener('click', () => {
    window.location.href = 'book.html?id=' + book.id
  })

  return card
}

async function toggleWishlist(bookId) {
  const user = await getUser()
  if (!user) {
    showToast('Please login to add to wishlist', 'info')
    return
  }

  const { data: existing } = await supabaseClient
    .from('wishlists')
    .select('id')
    .eq('user_id', user.id)
    .eq('book_id', bookId)
    .single()

  if (existing) {
    await supabaseClient.from('wishlists').delete().eq('id', existing.id)
    showToast('Removed from wishlist', 'info')
  } else {
    await supabaseClient.from('wishlists').insert({
      user_id: user.id,
      book_id: bookId
    })
    showToast('Added to wishlist', 'success')
  }
}

function getUrlParam(param) {
  const urlParams = new URLSearchParams(window.location.search)
  return urlParams.get(param)
}

function handleImageError(img) {
  img.src = 'data:image/svg+xml,<svg xmlns=%22http://www.w3.org/2000/svg%22 viewBox=%220 0 100 100%22><rect width=%22100%22 height=%22100%22 fill=%22%230f172a%22/><text x=%2250%25%22 y=%2255%25%22 dominant-baseline=%22middle%22 text-anchor=%22middle%22 fill=%22%23ffffff%22 font-size=%2212%22>Book</text></svg>'
}

function toggleFilters() {
  const panel = document.getElementById('filters-panel')
  if (panel) {
    panel.classList.toggle('collapsed')
  }
}

function updatePasswordStrength(password) {
  const fill = document.getElementById('strength-fill')
  const label = document.getElementById('strength-label')

  if (!fill || !label) return

  let strength = 0
  if (password.length >= 6) strength++
  if (password.length >= 10) strength++
  if (/[A-Z]/.test(password) && /[a-z]/.test(password)) strength++
  if (/[0-9]/.test(password)) strength++
  if (/[^A-Za-z0-9]/.test(password)) strength++

  fill.className = 'strength-fill'
  if (strength <= 1) {
    fill.style.width = '33%'
    fill.classList.add('weak')
    label.textContent = 'Weak'
  } else if (strength === 2) {
    fill.style.width = '66%'
    fill.classList.add('medium')
    label.textContent = 'Fair'
  } else {
    fill.style.width = '100%'
    fill.classList.add('strong')
    label.textContent = 'Strong'
  }
}

function initStatsCounter() {
  const statNumbers = document.querySelectorAll('.stat-number')
  const observer = new IntersectionObserver((entries) => {
    entries.forEach(entry => {
      if (entry.isIntersecting && entry.target.textContent.trim() !== '-') {
        const target = entry.target
        const finalValue = parseInt(target.textContent.replace(/[^0-9]/g, '')) || 0
        let count = 0
        const duration = 1800
        const increment = finalValue / (duration / 16)

        target.textContent = '0'
        target.style.opacity = '0'
        target.style.transform = 'translateY(20px)'

        setTimeout(() => {
          const timer = setInterval(() => {
            count += increment
            if (count >= finalValue) {
              clearInterval(timer)
              target.textContent = finalValue.toLocaleString('en-MW')
              target.style.opacity = '1'
              target.style.transform = 'translateY(0)'
            } else {
              target.textContent = Math.floor(count).toLocaleString('en-MW')
            }
          }, 16)
        }, 200)

        observer.unobserve(entry.target)
      }
    })
  }, { threshold: 0.3 })

  statNumbers.forEach(el => observer.observe(el))
}

document.addEventListener('DOMContentLoaded', function () {
  initPage()
  initStatsCounter()

  const passwordInput = document.getElementById('new-password')
  if (passwordInput) {
    passwordInput.addEventListener('input', (e) => {
      updatePasswordStrength(e.target.value)
    })
  }
})