// Hands the address to the phone's own share sheet, or else to the clipboard. Nothing goes to us.
const address = document.querySelector('link[rel=canonical]').href
for (const button of document.querySelectorAll('.share')) {
  const label = button.textContent
  button.addEventListener('click', async () => {
    let said = 'Link copied'
    try {
      if (navigator.share) return await navigator.share({ title: 'Ding for Mac', url: address })
      await navigator.clipboard.writeText(address)
    } catch (error) {
      if (error.name === 'AbortError') return
      said = new URL(address).host
    }
    button.textContent = document.querySelector('#shared').textContent = said
    setTimeout(() => { button.textContent = label }, 4000)
  })
}
