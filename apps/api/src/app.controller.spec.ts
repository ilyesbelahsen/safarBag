import { AppController } from './app.controller.js';

describe('AppController', () => {
  it('reports that the API process is healthy', () => {
    expect(new AppController().getHealth()).toEqual({ status: 'ok' });
  });
});
