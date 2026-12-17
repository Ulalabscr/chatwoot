import languagesConfig from '../../../../../config/initializers/languages.rb?raw';
import messages from '../index';

const localeFiles = import.meta.glob('../locale/*/*.json', {
  eager: true,
  import: 'default',
});

describe('dashboard i18n', () => {
  // Ulá Labs: el fork empaqueta solo estos idiomas (ver BRANDING.md)
  it('bundles only the Ulábot locales, all enabled in the backend', () => {
    const enabledLocales = Array.from(
      languagesConfig.matchAll(/iso_639_1_code: '([^']+)', enabled: true/g),
      match => match[1]
    );

    const ulabotLocales = ['en', 'es', 'pt', 'pt_BR'];

    expect(Object.keys(messages).sort()).toEqual(ulabotLocales);
    expect(enabledLocales).toEqual(expect.arrayContaining(ulabotLocales));
  });

  it('merges every file of a bundled locale without overwriting a key', () => {
    Object.entries(localeFiles).forEach(([path, translations]) => {
      const locale = path.split('/')[2];
      if (!messages[locale]) return;

      Object.entries(translations).forEach(([key, value]) => {
        expect(messages[locale][key], `${path} ${key}`).toEqual(value);
      });
    });
  });
});
