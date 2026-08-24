/** @type {import('tailwindcss').Config} */
export default {
  content: ['./index.html', './src/**/*.{js,ts,jsx,tsx}'],
  theme: {
    extend: {
      colors: {
        brand: {
          50: '#eef1fd',
          100: '#dde3fb',
          200: '#b8c4f6',
          300: '#8fa0f0',
          400: '#5c72e6',
          500: '#3a4ddb',
          600: '#2c3ec7',
          700: '#2532a3',
          800: '#1f2a80',
          900: '#1c2666',
        },
        navy: {
          50: '#eef0f8',
          200: '#b6bcdc',
          400: '#5d6aa8',
          700: '#1c2554',
          800: '#141b42',
          900: '#0d1230',
          950: '#080b1e',
        },
      },
      fontFamily: {
        sans: ['"Segoe UI"', 'Inter', 'system-ui', 'sans-serif'],
      },
      boxShadow: {
        card: '0 1px 2px 0 rgb(0 0 0 / 0.04), 0 1px 3px 0 rgb(0 0 0 / 0.06)',
      },
    },
  },
  plugins: [],
}
