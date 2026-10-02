// Ulábot: solo se empaquetan estos idiomas para reducir el peso de la carga inicial. Ver BRANDING.md.
// Los demás idiomas de config/initializers/languages.rb se muestran en inglés (fallbackLocale).
const localeFiles = import.meta.glob(
  [
    './locale/en/*.json',
    './locale/es/*.json',
    './locale/pt/*.json',
    './locale/pt_BR/*.json',
  ],
  { eager: true, import: 'default' }
);

const messages = {};

Object.entries(localeFiles).forEach(([path, translations]) => {
  const locale = path.split('/')[2];
  messages[locale] = { ...messages[locale], ...translations };
});

export default messages;
