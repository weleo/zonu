// Hands the address to the phone's own share sheet, or else to the clipboard. Nothing goes to us.
const address = document.querySelector('link[rel=canonical]').href
for (const button of document.querySelectorAll('.share')) {
  const label = button.textContent
  button.addEventListener('click', async () => {
    let said = 'Link copied', lost = false
    try {
      if (navigator.share) return await navigator.share({ title: 'Ding for Mac', url: address })
      await navigator.clipboard.writeText(address)
    } catch (error) {
      if (error.name === 'AbortError') return
      // Then the address is there to select or to type.
      said = 'Couldn’t copy the link', lost = true
    }
    if (lost && button.nextElementSibling?.className !== 'address') {
      const line = document.createElement('small')
      line.className = 'address'
      line.textContent = address
      button.after(line)
    }
    button.textContent = said
    document.querySelector('#shared').textContent = lost ? `${said}: ${address}` : said
    setTimeout(() => { button.textContent = label }, 4000)
  })
}
